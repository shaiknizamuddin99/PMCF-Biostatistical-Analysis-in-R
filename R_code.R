#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#                Loading required libraries                   N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(tidyr)
  library(purrr)
  library(stringr)
  library(readxl)
  library(writexl)
})

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#                  Project Output Folder                      N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

output_dir <- "Tables & Graphs"

if (!dir.exists(output_dir)) {
  dir.create(output_dir, recursive = TRUE)
}

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#      Task 1 – Data Preparation & Derived Variables          N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

# Import data
#--------------------------------------------------------------

# Place data.xlsx in the same folder as this script
raw <- read_excel("data.xlsx", sheet = 1)
stopifnot(!anyDuplicated(raw$RECID))
stopifnot(nrow(raw) == 42, ncol(raw) == 23)

original_names <- names(raw)

names(raw) <- c(
  "recid", "device_name", "device_combination", "age_group",
  "indication", "initial_procedure_date", "followup_date",
  "followup_months", "revision_surgery", "performance_rating",
  "safety_complications", "vas_pre_assessed",
  "vas_scale_pre_text", "vas_pre_raw",
  "vas_post_assessed", "vas_scale_post_text",
  "vas_post_raw", "subsequent_vas_flag",
  "subsequent_pain_level", "subsequent_pain_weeks",
  "pro_instrument", "pro_pre_raw", "pro_post_raw"
)

#--------------------------------------------------------------
# Derived variables
#--------------------------------------------------------------

df <- raw %>%
  mutate(
    success = if_else(
      str_detect(performance_rating, "Excellent|Good"),
      1L, 0L
    ),
    ae_free = if_else(
      safety_complications == "No complications observed",
      1L, 0L
    )
  )

#--------------------------------------------------------------
# Analysis populations
#--------------------------------------------------------------

pooled <- df
stopifnot(nrow(pooled) == 42)

extract_scale_max <- function(x) {
  as.numeric(str_match(x, "[-\u2013\u2014]\\s*([0-9]+)")[,2])
}

vas_cc <- df %>%
  filter(
    vas_pre_assessed == "Yes",
    vas_post_assessed == "Yes",
    !is.na(vas_pre_raw),
    !is.na(vas_post_raw)
  ) %>%
  mutate(
    scale_max_pre  = map_dbl(vas_scale_pre_text, extract_scale_max),
    scale_max_post = map_dbl(vas_scale_post_text, extract_scale_max)
  )

stopifnot(
  all(vas_cc$scale_max_pre %in% c(10,20)),
  all(vas_cc$scale_max_post %in% c(10,20))
)

pro_cc <- df %>%
  filter(
    !is.na(pro_pre_raw),
    !is.na(pro_post_raw)
  ) %>%
  mutate(
    instrument_label = case_when(
      str_detect(pro_instrument, "SANE")   ~ "SANE (0-100)",
      str_detect(pro_instrument, "ASES")   ~ "ASES (0-100)",
      str_detect(pro_instrument, "Oxford") ~ "Oxford Shoulder Score (0-48)",
      TRUE ~ pro_instrument
    ),
    instrument_label = factor(
      instrument_label,
      levels = c(
        "SANE (0-100)",
        "ASES (0-100)",
        "Oxford Shoulder Score (0-48)"
      )
    )
  )

#--------------------------------------------------------------
# Summary
#--------------------------------------------------------------

cat("========== Column Rename Map ==========\n")

print(
  data.frame(
    Original = original_names,
    Clean = names(raw)
  ),
  right = FALSE
)

cat("\n========== Analysis Populations ==========\n")

cat("Pooled population      :", nrow(pooled), "\n")
cat("VAS complete cases     :", nrow(vas_cc), "\n")

pro_counts <- pro_cc %>%
  count(instrument_label, name = "N")

cat("SANE complete cases    :",
    pro_counts$N[pro_counts$instrument_label == "SANE (0-100)"], "\n")

cat("ASES complete cases    :",
    pro_counts$N[pro_counts$instrument_label == "ASES (0-100)"], "\n")

cat("Oxford complete cases  :",
    pro_counts$N[pro_counts$instrument_label ==
                   "Oxford Shoulder Score (0-48)"], "\n")

cat("Total PRO complete     :", nrow(pro_cc), "\n")

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#          Task 2 – Primary Performance Endpoint              N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

one_sample_prop_test <- function(x, n, p0, label) {

  phat <- x / n
  ase  <- sqrt(phat * (1 - phat) / n)
  z    <- (phat - p0) / sqrt(p0 * (1 - p0) / n)

  bt_two <- binom.test(x, n, p = p0, alternative = "two.sided")
  bt_one <- binom.test(x, n, p = p0, alternative = "greater")

  tibble(
    Test = label,
    N = n,
    Proportion = phat,
    ASE = ase,
    `Z-Value` = z,
    `95% CI Lower` = bt_two$conf.int[1],
    `95% CI Upper` = bt_two$conf.int[2],
    `One-sided P-value` = bt_one$p.value,
    `Two-sided P-value` = bt_two$p.value
  )
}

x <- sum(pooled$success)
n <- nrow(pooled)

table1 <- one_sample_prop_test(
  x,
  n,
  p0 = 0.55,
  label = sprintf("Test for H0: (p0 = 0.55), N = %d", n)
)

cat("\n========== Table 1 ==========\n")
print(as.data.frame(table1), row.names = FALSE)

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#       Task 3 – TOST Equivalence Assessment (Table 2)        N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

# TOST Calculations
#--------------------------------------------------------------

tost_prop <- function(x, n, p0, alternative){

  phat <- x / n

  z <- (phat - p0) / sqrt(p0 * (1 - p0) / n)

  if(alternative == "greater"){
    p_normal <- 1 - pnorm(z)
  } else {
    p_normal <- pnorm(z)
  }

  p_exact <- binom.test(
    x,
    n,
    p = p0,
    alternative = alternative
  )$p.value

  list(
    phat = phat,
    z = z,
    p_normal = p_normal,
    p_exact = p_exact
  )
}

x <- sum(pooled$success)
n <- nrow(pooled)

lower_b <- tost_prop(x,n,p0 = 0.50,alternative = "greater")
upper_b <- tost_prop(x,n,p0 = 0.60,alternative = "less")

equivalence_declared <-
  (lower_b$p_exact < 0.05) &  (upper_b$p_exact < 0.05) 
table2 <- tibble(

  Test = c(
    "Lower Bound Test [H0: p <= 0.50]",
    "Upper Bound Test [H0: p >= 0.60]"
  ),

  `Observed Proportion` = round(c(lower_b$phat, upper_b$phat),4),

  `H0 Rejected (Normal)` = c(
    ifelse(lower_b$p_normal<0.05,"Yes","No"),
    ifelse(upper_b$p_normal<0.05,"Yes","No")
  ),

  `H0 Rejected (Exact)` = c(
    ifelse(lower_b$p_exact<0.05,"Yes","No"),
    ifelse(upper_b$p_exact<0.05,"Yes","No")
  ),

  `Normal-approx P-value` = signif(
    c(lower_b$p_normal, upper_b$p_normal),4
  ),

  `Exact P-value` = signif(
    c(lower_b$p_exact, upper_b$p_exact),4
  )

)
cat("\n=====================================================\n")
cat("Table 2 - TOST Equivalence Assessment\n")
cat("=====================================================\n")
print(as.data.frame(table2), row.names = FALSE)
cat("\n-----------------------------------------------------\n")
cat(
  "Overall Equivalence Declared :",
  ifelse(equivalence_declared, "YES", "NO"),
  "\n"
)

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#            Task 4 – Secondary Safety Endpoint               N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

table3 <- one_sample_prop_test(

  x = sum(pooled$ae_free),
  n = nrow(pooled),
  p0 = 0.979,

  label = sprintf(
    "Test for H0: (p = 0.979), N = %d",
    nrow(pooled)
  )
)

cat("\n========== Table 3 ==========\n")
print(as.data.frame(table3), row.names = FALSE)

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#             Task 5 – VAS Pain Outcome Analysis              N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

#--------------------------------------------------------------
# Rescale VAS scores to a common 0–10 scale
#--------------------------------------------------------------

vas_cc <- vas_cc %>%
  mutate(
    pre_10  = vas_pre_raw / scale_max_pre * 10,
    post_10 = vas_post_raw / scale_max_post * 10
  )

#--------------------------------------------------------------
# Standardize to pooled Z-scores
#--------------------------------------------------------------

vas_cc <- vas_cc %>%
  mutate(
    pre_z  = as.numeric(scale(pre_10)),
    post_z = as.numeric(scale(post_10))
  )

#--------------------------------------------------------------
# Summary Function
#--------------------------------------------------------------

summarize_vas <- function(data, group_label) {

  tt <- t.test(data$post_z, data$pre_z, paired = TRUE)

  tibble(
    Group = group_label,
    `N (paired)` = nrow(data),
    `Mean Pre (0-10)` = mean(data$pre_10, na.rm = TRUE),
    `SD Pre` = sd(data$pre_10, na.rm = TRUE),
    `Mean Post (0-10)` = mean(data$post_10, na.rm = TRUE),
    `SD Post` = sd(data$post_10, na.rm = TRUE),
    `Mean Diff (Z-score)` = unname(tt$estimate),
    `95% CI Lower` = tt$conf.int[1],
    `95% CI Upper` = tt$conf.int[2]
  )
}

#--------------------------------------------------------------
# Split by Device
#--------------------------------------------------------------

vas_cocr <- vas_cc %>%
  filter(str_detect(device_name, "CoCr"))

vas_titanium <- vas_cc %>%
  filter(str_detect(device_name, "Titanium"))

#--------------------------------------------------------------
# Table 4
#--------------------------------------------------------------

table4 <- bind_rows(
  summarize_vas(vas_cocr, "CoCr"),
  summarize_vas(vas_titanium, "Titanium"),
  summarize_vas(vas_cc, "Pooled")
)

table4 <- table4 %>%
  mutate(
    across(where(is.numeric), ~ round(.x, 4))
  )

cat("\n=====================================================\n")
cat("Table 4 - VAS Pain Outcome Analysis\n")
cat("=====================================================\n")

print(as.data.frame(table4), row.names = FALSE)

#--------------------------------------------------------------
# Figure 1 – Box Plot
#--------------------------------------------------------------

vas_long <- vas_cc %>%
  select(recid, device_name, pre_10, post_10) %>%
  pivot_longer(
    cols = c(pre_10, post_10),
    names_to = "timepoint",
    values_to = "score_10"
  ) %>%
  mutate(
    timepoint = factor(
      if_else(
        timepoint == "pre_10",
        "Pre-operative",
        "Post-operative"
      ),
      levels = c("Pre-operative", "Post-operative")
    )
  )

fig1 <- ggplot(
  vas_long,
  aes(
    x = timepoint,
    y = score_10,
    fill = timepoint
  )
) +
  geom_boxplot(
    width = 0.55,
    alpha = 0.85,
    outlier.shape = 21
  ) +
  facet_wrap(
    ~device_name,
    labeller = label_wrap_gen(28)
  ) +
  scale_fill_manual(
    values = c(
      "Pre-operative" = "#E07A5F",
      "Post-operative" = "#3D8DAB"
    ),
    guide = "none"
  ) +
  labs(
    title = "Figure 1. Rescaled VAS Scores (0–10)",
    subtitle = "Complete-case VAS subset (N = 29)",
    x = NULL,
    y = "VAS Score (0–10)"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    strip.text = element_text(face = "bold"),
    plot.title = element_text(face = "bold")
  )

print(fig1)

ggsave(
  filename = file.path(output_dir, "Figure1_VAS_Boxplot_by_Device.png"),
  plot = fig1,
  width = 8,
  height = 5,
  dpi = 300
)

#--------------------------------------------------------------
# Figure 2 – Forest Plot
#--------------------------------------------------------------

table4_fig <- table4 %>%
  mutate(
    Group = factor(
      Group,
      levels = c("Pooled", "Titanium", "CoCr")
    )
  )

fig2 <- ggplot(
  table4_fig,
  aes(
    x = `Mean Diff (Z-score)`,
    y = Group
  )
) +
  geom_vline(
    xintercept = 0,
    linetype = "dashed",
    colour = "grey40"
  ) +
  geom_pointrange(
    aes(
      xmin = `95% CI Lower`,
      xmax = `95% CI Upper`
    ),
    size = 0.8,
    colour = "#3D8DAB"
  ) +
  labs(
    title = "Figure 2. Standardized VAS Mean Difference",
    subtitle = "Negative values indicate pain reduction (clinical improvement)",
    x = "Mean Difference (Post − Pre, Z-score)",
    y = NULL
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold")
  )

print(fig2)

ggsave(
  filename = file.path(output_dir, "Figure2_VAS_Forest_Plot.png"),
  plot = fig2,
  width = 8,
  height = 4.5,
  dpi = 300
)

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#             Task 6 – PRO Questionnaire Summary              N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

# Summary Function
#--------------------------------------------------------------

summarize_pro <- function(data, instrument_name) {

  tt <- t.test(
    data$pro_post_raw,
    data$pro_pre_raw,
    paired = TRUE
  )

  tibble(
    Instrument = instrument_name,
    `N (paired)` = nrow(data),
    `Mean Pre` = mean(data$pro_pre_raw, na.rm = TRUE),
    `Mean Post` = mean(data$pro_post_raw, na.rm = TRUE),
    `Mean Diff (Post-Pre)` = unname(tt$estimate),
    `95% CI Lower` = tt$conf.int[1],
    `95% CI Upper` = tt$conf.int[2]
  )
}

#--------------------------------------------------------------
# Device-level check
#--------------------------------------------------------------

device_counts_by_instrument <- pro_cc %>%
  count(instrument_label, device_name)

cat("\n=====================================================\n")
cat("PRO Complete-Case Counts by Instrument × Device\n")
cat("=====================================================\n")

print(as.data.frame(device_counts_by_instrument))

#--------------------------------------------------------------
# Table 5
#--------------------------------------------------------------

table5 <- pro_cc %>%
  group_by(instrument_label) %>%
  group_split() %>%
  map_dfr(~ summarize_pro(
    .x,
    as.character(unique(.x$instrument_label))
  ))

table5 <- table5 %>%
  mutate(
    Instrument = factor(
      Instrument,
      levels = c(
        "SANE (0-100)",
        "ASES (0-100)",
        "Oxford Shoulder Score (0-48)"
      )
    )
  ) %>%
  arrange(Instrument) %>%
  mutate(
    Instrument = as.character(Instrument)
  ) %>%
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 2)
    )
  )

cat("\n=====================================================\n")
cat("Table 5 - PRO Questionnaire Summary\n")
cat("=====================================================\n")

print(as.data.frame(table5), row.names = FALSE)

#--------------------------------------------------------------
# Figure 3 – Forest Plot
#--------------------------------------------------------------

table5_fig <- table5 %>%
  mutate(
    Instrument = factor(
      Instrument,
      levels = rev(c(
        "SANE (0-100)",
        "ASES (0-100)",
        "Oxford Shoulder Score (0-48)"
      ))
    )
  )

fig3 <- ggplot(
  table5_fig,
  aes(
    x = `Mean Diff (Post-Pre)`,
    y = Instrument
  )
) +
  geom_vline(
    xintercept = 0,
    linetype = "dashed",
    colour = "grey40"
  ) +
  geom_pointrange(
    aes(
      xmin = `95% CI Lower`,
      xmax = `95% CI Upper`
    ),
    size = 0.8,
    colour = "#3D8DAB"
  ) +
  labs(
    title = "PRO Score Mean Difference (Post - Pre), with 95% CI",
    subtitle = "Positive values indicate functional improvement",
    x = "Mean Difference (raw instrument units)",
    y = NULL
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold")
  )

print(fig3)

ggsave(
  file.path(output_dir, "Figure3_PRO_Forest_Plot.png"),
  plot = fig3,
  device = "png",
  width = 8,
  height = 4.5,
  dpi = 300,
  bg = "white"
)

#--------------------------------------------------------------
# Figure 4 – Individual Patient Slope Plot
#--------------------------------------------------------------

pro_long <- pro_cc %>%
  select(
    recid,
    device_name,
    instrument_label,
    pro_pre_raw,
    pro_post_raw
  ) %>%
  pivot_longer(
    cols = c(pro_pre_raw, pro_post_raw),
    names_to = "timepoint",
    values_to = "score"
  ) %>%
  mutate(
    timepoint = factor(
      if_else(
        timepoint == "pro_pre_raw",
        "Pre-operative",
        "Post-operative"
      ),
      levels = c(
        "Pre-operative",
        "Post-operative"
      )
    )
  )

fig4 <- ggplot(
  pro_long,
  aes(
    x = timepoint,
    y = score,
    group = recid,
    colour = device_name
  )
) +
  geom_line(alpha = 0.6) +
  geom_point(size = 2) +
  facet_wrap(
    ~instrument_label,
    scales = "free_y"
  ) +
  scale_color_manual(
    values = c(
      "Arthrex Univers II Humeral Head (CoCr)" = "#3D8DAB",
      "Arthrex Univers II Titanium Humeral Head" = "#E07A5F"
    ),
    name = "Device"
  ) +
  labs(
    title = "Individual Patient PRO Scores, Pre- vs. Post-operative",
    subtitle = "Each line represents one patient",
    x = NULL,
    y = "PRO Score"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    strip.text = element_text(face = "bold"),
    plot.title = element_text(face = "bold"),
    legend.position = "bottom"
  )

print(fig4)

ggsave(
  file.path(output_dir, "Figure4_PRO_Individual_Level.png"),
  plot = fig4,
  device = "png",
  width = 9,
  height = 5.5,
  dpi = 300,
  bg = "white"
)

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#               Export All Output Tables                      N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN

write_xlsx(
  list(
    Table1_Primary_Endpoint = as.data.frame(table1),
    Table2_TOST_Equivalence = as.data.frame(table2),
    Table3_Safety_Endpoint  = as.data.frame(table3),
    Table4_VAS_Summary      = as.data.frame(table4),
    Table5_PRO_Summary      = as.data.frame(table5)
  ),
  path = file.path(output_dir, "PMCF_Output_Tables.xlsx")
)

cat("\n=====================================================\n")
cat("Analysis Completed Successfully!\n")
cat("=====================================================\n")
cat("Total Patients Analysed :", nrow(pooled), "\n")
cat("VAS Complete Cases      :", nrow(vas_cc), "\n")
cat("PRO Complete Cases      :", nrow(pro_cc), "\n")
cat("\n") 
cat("\n") 
cat("Output folder :", normalizePath(output_dir), "\n")
cat("Excel file    : PMCF_Output_Tables.xlsx\n")
cat("Figures Saved : Figure1–Figure4\n")
cat("Tables Saved  : Table1–Table5\n")

#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
#                      END OF THE CODE                        N
#NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN