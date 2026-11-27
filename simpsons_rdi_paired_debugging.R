knitr::opts_chunk$set(echo = TRUE)
# https://r.geocompx.org/spatial-class.html#prerequisites
library(sf) # vector
library(dplyr) # data manipulation
library(spData) # spatial data
library(ggplot2)
library(stringr)
library(tidyverse)
library(corrplot)
library(ggrepel)
library(ggthemes)
library(viridis)
library(ggcorrplot)
library(reshape2)
library(gridExtra)
years <- c(
  # 1986,
  # 1991,
  1996,
  2001,
  2006,
  2011,
  2016,
  2021)


save_plot <- function(p, fname) {
  png(filename=fname, width = 2700, height = 1800, units = "px", res=300)
  plot(p)
  dev.off()
}

last_four_char_year <- function(x) {
  return(substr(x, nchar(x) - 4 + 1, nchar(x)))
}

# GRAPHING FUNCTIONS

add_age_column <- function(data) {
  data$birth_year_cieling <- sapply(data$cohort, last_four_char_year)
  data$birth_year_cieling <- as.numeric(data$birth_year_cieling)
  data$age_floor <- data$census_year - data$birth_year_cieling
  data <- data[,!names(data) %in% c('birth_year_cieling')]
  data$cohort <- gsub("_", "-", data$cohort)
  return(data)
}

calculate_age_cohort <- function(x) {
  if (str_equal(x, 'ctuid_2021') || str_equal(x, 'pop_total')) {
    return(x)
  } else {
    # Example: x = 'c_1922_1926_in_2021' -> '95-99 (b. 1922-1926)'
    current_year <- as.numeric(substr(x, 16, 19))
    floor_birth_year <- as.numeric(substr(x, 3, 6))
    cieling_birth_year <- as.numeric(substr(x, 8, 11))
    floor_age <- current_year - cieling_birth_year
    cieling_age <- current_year - floor_birth_year
    
    label <- paste("Age ", floor_age, '-', cieling_age, ' (b. ', floor_birth_year, "-", cieling_birth_year, ")", sep = "")
    return(label)
  }
}

census_tracts = read_sf('./data/boundaries/ct.gpkg')

all_indices <- data.frame(matrix(nrow = 0, ncol = 17)) 
names(all_indices) = c('ctuid_2021', 'pop_total', 'n_sum', 'N_term', 'index', 'rdi_in_year_percentile','year',
                       "commute_non_auto","commute_walk","recent_migrants_outside_canada","non_movers","single_detached","non_family_hhlds","rental","dwell_bedrooms_0_to_1","pop_density_per_km","dwell_density_per_km")
all_indices <- all_indices %>% mutate(ctuid_2021 = as.character(ctuid_2021))
for (year in years) {
  counts_fname = paste('data/output/cohort_by_census_tract_adjusted/', year, '.csv', sep="")
  counts = read.csv(counts_fname,
                    colClasses=c("ctuid_2021" = "character"))
  counts <- counts %>% 
    replace(is.na(.), 0) %>%
    filter(pop_total >= 5)
  # Using bin size of 5 to avoid outlier census tracts and artifacts from census tract adjustment
  names(counts) <- lapply(names(counts), calculate_age_cohort)
  
  
  # CREATE 85+ AGE GROUP (1996 onwards)
  remove <- c('ctuid_2021', 'pop_total')
  age_groups <- names(counts)
  age_groups <- age_groups[! age_groups %in% remove]
  
  counts$not_age_85_plus = rowSums(counts[,names(counts) %in% age_groups])
  counts$age_85_plus = counts$pop_total - counts$not_age_85_plus
  counts$age_85_plus[counts$age_85_plus < 0] <- 0
  counts <- counts %>% select(-contains(c("not_age_85_plus")))
  # StatCan rounding to 5 means that there are more people in sum(age groups) than pop_total 
  # The method I use here means that the 85 plus cohort absorbs any negative error, potentially undercounting them
  
  # PAIR AGE GROUPS
  counts <- counts %>% 
    mutate(
      pair_0_35 = select(., (starts_with("Age 0-4") | starts_with("Age 35-39"))) %>% rowSums(),
      pair_5_40 = select(., (starts_with("Age 5-9") | starts_with("Age 40-44"))) %>% rowSums(),
      pair_10_45 = select(., (starts_with("Age 10-14") | starts_with("Age 45-49"))) %>% rowSums(),
      pair_15_50 = select(., (starts_with("Age 15-19") | starts_with("Age 50-54"))) %>% rowSums()
    )
  
  counts <- counts %>% select(-contains(c("Age 0-4",
                                          "Age 5-9",
                                          "Age 10-14",
                                          "Age 15-19",
                                          "Age 35-39",
                                          "Age 40-44",
                                          "Age 45-49",
                                          "Age 50-54",
                                          "Age 85-89", # remove older age groups to make an 85+ bucket
                                          "Age 90-94",
                                          "Age 95-99"
  )
  )
  )
  
  remove <- c('ctuid_2021', 'pop_total')
  age_groups <- names(counts)
  age_groups <- age_groups[! age_groups %in% remove]  
  simpsons_rdi <- counts[,names(counts) %in% remove]
  simpsons_rdi$n_sum <- 0
  for (cohort in age_groups) {
    counts[[cohort]] <- round(counts[[cohort]], 0)
    # The formula breaks for cohort values between 0 and 1
    cohort_term <- counts[[cohort]] * (counts[[cohort]] - 1)
    simpsons_rdi$n_sum <- simpsons_rdi$n_sum + cohort_term
  }
  simpsons_rdi$N_term <- simpsons_rdi$pop_total * (simpsons_rdi$pop_total - 1)
  simpsons_rdi$index <- 1 / (1 - (simpsons_rdi$n_sum / simpsons_rdi$N_term))
  RDI_fname <- paste('data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_', year, '.csv', sep="")
  write.csv(simpsons_rdi, file=RDI_fname)
  
  simpsons_rdi_histogram <- ggplot(simpsons_rdi, aes(x=index)) +
    geom_histogram(binwidth=0.005) +
    theme_minimal() +
    xlim(c(1,1.25))
  
  histogram_fname <- paste('./data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_histogram_', year, ".png", sep="")
  save_plot(simpsons_rdi_histogram, histogram_fname)
  
  simpsons_rdi$year = year
  simpsons_rdi$rdi_in_year_percentile <- percent_rank(simpsons_rdi$index)
  
  # attach that year's census characteristic
  characteristic_fname = paste("data/output/ct_characteristics/ct_characteristic_rates_census_tract_", year, ".csv", sep="")
  characteristic_rates_lookup = read.csv(characteristic_fname,
                                         colClasses=c("ctuid_2021" = "character"))
  
  simpsons_rdi <- simpsons_rdi %>%
    left_join(characteristic_rates_lookup,
              by=c('ctuid_2021' = 'ctuid_2021'))
  
  all_indices <- bind_rows(all_indices, simpsons_rdi)
  
  merged <- census_tracts %>%
    right_join(simpsons_rdi,
               by=c('CTUID' = 'ctuid_2021'))
  
  # map of in-year percentile of index
  p <- ggplot(merged) + 
    geom_sf(aes(fill=rdi_in_year_percentile),linetype=0) +
    theme_void() +
    scale_fill_viridis_c() +
    # lims(fill=c(1, 1.25)) +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  
  map_fname = paste('./data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_percentile_map_', year, ".png", sep="")
  save_plot(p, map_fname)
  
  # map of index  
  p <- ggplot(merged) + 
    geom_sf(aes(fill=index),linetype=0) +
    theme_void() +
    scale_fill_viridis_c(option="magma") +
    # lims(fill=c(1, 1.25)) +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  
  map_fname = paste('./data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_map_', year, ".png", sep="")
  
  save_plot(p, map_fname)
  
  # Modal age groups 
  # TODO: Modal cohorts? Kind of a mess
  counts$mode <- counts[,names(counts) %in% c('pop_total')]
  counts$mode <- colnames(counts)[max.col(counts,ties.method="first")]
  merged_mode <- census_tracts %>%
    right_join(counts,
               by=c('CTUID' = 'ctuid_2021'))
  
  p <- ggplot(merged_mode) + 
    geom_sf(aes(fill=mode),linetype=0) +
    theme_void() +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  
  map_fname = paste('./data/analysis/census_tract_age_group_mode_', year, ".png", sep="")
  save_plot(p, map_fname)
  
  # attach that year's census characteristics
}

census_division_lookup = read.csv("./data/output/statistics/census_division/census_tract_census_division_lookup_table.csv",
                                  colClasses=c("ctuid_2021" = "character"))
rental_lookup = read.csv("./data/output/statistics/rental/census_tract_rental_lookup_table.csv",
                         colClasses=c("ctuid_2021" = "character"))

all_indices <- all_indices %>%
  left_join(census_division_lookup,
            by=c('ctuid_2021' = 'ctuid_2021'))
# geo_title is cd


# HISTOGRAM
histogram_all_years <- ggplot(all_indices, aes(index, colour=as.factor(year))) +
  geom_freqpoly(binwidth=0.01) +
  theme_minimal()

histogram_all_years_fname <- 'data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_histogram_all_years.png'
save_plot(histogram_all_years, histogram_all_years_fname)

# HISTOGRAM FACET CENSUS DIVISION

histogram_all_years <- ggplot(all_indices, aes(index, colour=as.factor(year))) +
  geom_freqpoly(binwidth=0.01) +
  facet_wrap(~geo_title) +
  theme_minimal()

histogram_all_years_fname <- 'data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_histogram_all_years_census_division.png'
save_plot(histogram_all_years, histogram_all_years_fname)

# BOXPLOT FACET YEAR AND CENSUS DIVISION
boxplot <- ggplot(all_indices, aes(x=as.factor(year), y=index)) +
  geom_boxplot() +
  theme_minimal()
save_plot(boxplot, "data/analysis/simpsons_rdi_paired/simpspons_rdi_paired_boxplot_years.png")
# SAVE DATA
all_years_rdi_fname <- 'data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_all_years.csv'
write.csv(all_indices, file=all_years_rdi_fname)

# MAP DATA
all_merged <- census_tracts %>%
  right_join(all_indices,
             by=c('CTUID' = 'ctuid_2021'))

all_years_map <- ggplot(all_merged) + 
  geom_sf(aes(fill=rdi_in_year_percentile),linetype=0) +
  facet_grid(~year) +
  labs(fill="In-Year Percentile of Simpson's RDI") +
  theme_void() +
  # lims(fill=c(1, 1.25)) +
  scale_fill_viridis_c() +
  theme(axis.text.x = element_blank(),
        axis.text.y = element_blank())
all_years_map_fname <- "data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_percentile_map_all_years_census_division.png"
save_plot(all_years_map, all_years_map_fname)

all_years_map <- ggplot(all_merged) + 
  geom_sf(aes(fill=index),linetype=0) +
  facet_grid(~year) +
  labs(fill="Simpson's RDI") +
  theme_void() +
  # lims(fill=c(1, 1.25)) +
  scale_fill_viridis_c(option="magma") +
  theme(axis.text.x = element_blank(),
        axis.text.y = element_blank())
all_years_map_fname <- "data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_map_all_years_census_division.png"
save_plot(all_years_map, all_years_map_fname)