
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
library(hexbin)


years <- c(
  # 1986,
  # 1991,
  1996,
  2001,
  2006,
  2011,
  2016,
  2021)

characteristics = c("commute_non_auto","commute_walk","recent_migrants_outside_canada","non_movers","single_detached","non_family_hhlds","rental","dwell_bedrooms_0_to_1","pop_density_per_km","dwell_density_per_km")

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

calculate_cohort <- function(x) {
  if (str_equal(x, 'ctuid_2021') || str_equal(x, 'pop_total')) {
    return(x)
  } else {
    # Example: x = 'c_1922_1926_in_2021' -> '(b. 1922-1926)'
    current_year <- as.numeric(substr(x, 16, 19))
    floor_birth_year <- as.numeric(substr(x, 3, 6))
    cieling_birth_year <- as.numeric(substr(x, 8, 11))
    floor_age <- current_year - cieling_birth_year
    cieling_age <- current_year - floor_birth_year
    
    label <- paste('b. ', floor_birth_year, "_", cieling_birth_year, sep = "")
    return(label)
  }
}

calculate_age <- function(x) {
  if (str_equal(x, 'ctuid_2021') || str_equal(x, 'pop_total')) {
    return(x)
  } else {
    # Example: x = 'c_1922_1926_in_2021' -> 'Age 95-99'
    current_year <- as.numeric(substr(x, 16, 19))
    floor_birth_year <- as.numeric(substr(x, 3, 6))
    cieling_birth_year <- as.numeric(substr(x, 8, 11))
    floor_age <- current_year - cieling_birth_year
    cieling_age <- current_year - floor_birth_year
    
    label <- paste("Age ", floor_age, '-', cieling_age, sep = "")
    return(label)
  }
}



group_into_life_stages <- function(counts, ignore_cols) {
  # CREATE 85+ AGE GROUP (1996 onwards)
  age_groups <- names(counts)
  age_groups <- age_groups[! age_groups %in% ignore_cols]
  cols_85_plus <- c('Age 85-89', 'Age 90-94', 'Age 95-99') # only in 2016 and 2021 data
  counts <- counts[,!names(counts) %in% cols_85_plus]
  
  counts$not_age_85_plus = rowSums(counts[,names(counts) %in% age_groups])
  counts$age_85_plus = counts$pop_total - counts$not_age_85_plus
  counts$age_85_plus[counts$age_85_plus < 0] <- 0
  counts <- counts %>% select(-contains(c("not_age_85_plus")))
  # StatCan rounding to 5 means that there are more people in sum(age groups) than pop_total 
  # The method I use here means that the 85 plus cohort absorbs any negative error, potentially undercounting them
  
  # PAIR AGE GROUPS
  grouped_df <- counts[,names(counts) %in% ignore_cols]
  # grouped_df$group_20_24 = counts$`Age 20-24`
  # grouped_df$group_25_34 = counts$`Age 25-29` + counts$`Age 30-34`
  # grouped_df$group_35_44_and_0_9 = counts$`Age 0-4`+ counts$`Age 5-9`+ counts$`Age 35-39`+ counts$`Age 40-44`
  # grouped_df$group_45_54_and_10_19 = counts$`Age 10-14`+ counts$`Age 15-19`+ counts$`Age 45-49`+ counts$`Age 50-54`
  # grouped_df$group_55_64 = counts$`Age 55-59` + counts$`Age 60-64`
  # grouped_df$group_65_74 = counts$`Age 65-69` + counts$`Age 70-74`
  # grouped_df$group_75_84 = counts$`Age 75-79` + counts$`Age 80-84`
  # grouped_df$group_85_plus = counts$age_85_plus
  
  grouped_df$a_early_adulthood = counts$`Age 20-24`
  grouped_df$b_young_adults = counts$`Age 25-29` + counts$`Age 30-34`
  grouped_df$c_early_middle_age = counts$`Age 0-4`+ 
    counts$`Age 5-9`+ 
    counts$`Age 10-14`+ 
    counts$`Age 15-19`+ 
    counts$`Age 35-39`+ 
    counts$`Age 40-44`+
    counts$`Age 45-49`+ 
    counts$`Age 50-54`
  grouped_df$d_late_middle_age = counts$`Age 55-59` + 
    counts$`Age 60-64` + 
    counts$`Age 65-69`
  grouped_df$e_early_older_adulthood = counts$`Age 70-74`+
    counts$`Age 75-79` + 
    counts$`Age 80-84`
  grouped_df$f_older_adulthood = counts$age_85_plus
  age_groups <- names(grouped_df)
  age_groups <- age_groups[! age_groups %in% ignore_cols]
  return(list(counts=grouped_df, age_groups=age_groups))
}

## Simpson's RDI Function

calculate_simpsons_rdi <- function(counts, age_groups, ignore_cols) {
  simpsons_rdi <- counts[,names(counts) %in% ignore_cols]
  simpsons_rdi$n_sum <- 0
  for (cohort in age_groups) {
    counts[[cohort]] <- round(counts[[cohort]], 0)
    # The formula breaks for cohort values between 0 and 1
    cohort_term <- counts[[cohort]] * counts[[cohort]]
    simpsons_rdi$n_sum <- simpsons_rdi$n_sum + cohort_term
  }
  simpsons_rdi$N_term <- simpsons_rdi$pop_total * simpsons_rdi$pop_total
  simpsons_rdi$index <- 1 / (simpsons_rdi$n_sum / simpsons_rdi$N_term)
  
  simpsons_rdi$year = year
  simpsons_rdi$rdi_in_year_percentile <- percent_rank(simpsons_rdi$index)
  
  # attach that year's census characteristic
  characteristic_fname = paste("data/output/ct_characteristics/ct_characteristic_rates_census_tract_", year, ".csv", sep="")
  characteristic_rates_lookup = read.csv(characteristic_fname,
                                         colClasses=c("ctuid_2021" = "character"))
  
  simpsons_rdi <- simpsons_rdi %>%
    left_join(characteristic_rates_lookup,
              by=c('ctuid_2021' = 'ctuid_2021'))
  
  # RDI_fname <- paste('data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_', year, '.csv', sep="")
  # write.csv(simpsons_rdi, file=RDI_fname)
  return(simpsons_rdi)
}

## Index of Segregation Function

calculate_index_of_seg <- function(counts, age_groups, ignore_cols, suffix) {
  index_of_seg_terms <- counts[,!names(counts) %in% ignore_cols]
  for(cohort in age_groups) {
    # cohort prop - everyone else prop
    index_of_seg_terms[[cohort]] <- 0.5 *(abs((counts[[cohort]] / sum(counts[[cohort]]) - ((counts$pop_total - counts[[cohort]]) / (sum(counts$pop_total) - sum(counts[[cohort]]))))))
  }
  
  index_of_seg_list <- colSums(index_of_seg_terms)
  index_of_seg <- data.frame(age_group=age_groups,
                             index = index_of_seg_list)
  # index_of_seg_fname <- paste("./data/analysis/index_of_seg/index_of_seg_", year, ".csv", sep="")
  # write.csv(index_of_seg, index_of_seg_fname)
  return(index_of_seg)
}

## Highest LQ Age Group Function

calculate_highest_lq_age_group <- function(counts, age_groups, ignore_cols, suffix) {
  lq_age_groups <- counts[,!names(counts) %in% ignore_cols]
  
  # Location quotient = (group in ct / ct) / (group in cma / cma)
  for (cohort in age_groups) {
    lq_age_groups[[cohort]] = ((counts[[cohort]] / counts[['pop_total']]) / (sum(counts[[cohort]]) / sum(counts[['pop_total']])))
  }
  write.csv(lq_age_groups, paste("./data/analysis/location_quotient_", suffix, "/location_quotients_", year, ".csv", sep=""))
  counts$highest_lq_age_group <- colnames(lq_age_groups)[max.col(lq_age_groups,ties.method="first")]
  return(counts[,names(counts) %in% c('ctuid_2021', 'highest_lq_age_group')])
}

## Calculations
# Stat collectors hold data from all years
create_stat_collectors <- function() {
  rdi <- data.frame(matrix(nrow = 0, ncol = 18)) 
  names(rdi) = c('ctuid_2021', 'pop_total', 'n_sum', 'N_term', 'index', 'rdi_in_year_percentile','year',
                 "commute_non_auto","commute_walk","recent_migrants_outside_canada","non_movers","single_detached",
                 "non_family_hhlds","rental","dwell_bedrooms_0_to_1",
                 "pop_density_per_km","dwell_density_per_km", "highest_lq_age_group")
  rdi <- rdi %>% 
    mutate(ctuid_2021 = as.character(ctuid_2021))%>% 
    mutate(highest_lq_age_group = as.character(highest_lq_age_group))
  
  seg <- data.frame(matrix(nrow = 0, ncol = 3))
  names(seg) <- c("year","age_group", "index")
  seg <- seg %>% mutate(age_group = as.character(age_group))
  
  lq <- data.frame(matrix(nrow=0, ncol= 20))
  names(lq) <- c("year", "ctuid_2021", "cohort", "lq")
  
  return(list(rdi= rdi, seg = seg, lq=lq))
}
# ------------------------------------------------------------------------------

# Index of Dissimilarity
# $D(AgeGroup_x, AgeGroup_y) = 0.5 * \sum_{Neighbourhood_i}{\big{|}{\frac{x_i}{X} - \frac{y_i}{Y}}\big{|}} * 100$

run_dissimilarity_analysis_year <- function (counts, year, ignore_cols, suffix) {
  counts <- counts %>% 
    replace(is.na(.), 0)
  age_groups <- names(counts)
  age_groups <- age_groups[! age_groups %in% ignore_cols]
  
  M <- matrix(, 
              nrow=length(age_groups),
              ncol=length(age_groups),
              dimnames=list(age_groups,age_groups)
  )
  
  for (colX in age_groups) {
    for (colY in age_groups) {
      X <- counts[colX] / sum(counts[colX])
      Y <- counts[colY] / sum(counts[colY])
      index_XY <- 0.5 * sum(abs(X - Y))
      M[colX, colY] <- index_XY
    }
  }
  dissimilarity_fname <- paste('data/analysis/index_of_dissimilarity_', suffix, '/dissimilarity_', year, '.csv', sep="")
  write.csv(M, file=dissimilarity_fname)
  
  M <- round(M, 2)
  M_df <- melt(M)
  dissimilarity_plot <- ggplot(M_df, aes(x=Var1, y=Var2, fill=value, label=value)) +
    geom_raster() +
    geom_text() +
    # scale_fill_gradient(low='white', high='black') +
    labs(x='Age Group (Cohort)',
         y= 'Age Group (Cohort)',
         title = paste('Index of Dissimilarity for', year),
         fill = 'Index'
    ) +
    lims(fill=c(0,0.51)) +
    theme_minimal() + 
    theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust=1))
  dissimilarity_plot_fname <- paste('data/analysis/index_of_dissimilarity_', suffix, '/dissimilarity_', year, '.png', sep="")
  save_plot(dissimilarity_plot, dissimilarity_plot_fname)
}

for (year in years) {
  counts_fname = paste('data/output/cohort_by_census_tract_adjusted/', year, '.csv', sep="")
  counts = read.csv(counts_fname,
                    colClasses=c("ctuid_2021" = "character"))
  counts <- counts %>% 
    replace(is.na(.), 0)
  ignore_cols <- c('ctuid_2021', 'pop_total')
  
  # cohort ID
  cohort_counts = counts
  names(cohort_counts) <- lapply(names(cohort_counts), calculate_age_cohort)
  run_dissimilarity_analysis_year(cohort_counts, year, ignore_cols, 'cohort')
  
  # paired ID
  paired_counts = counts
  names(paired_counts) <- lapply(names(paired_counts), calculate_age)
  group_paired_counts <- group_into_life_stages(paired_counts, ignore_cols)
  paired_counts <- group_paired_counts$counts
  run_dissimilarity_analysis_year(paired_counts, year, ignore_cols, 'paired')
}


# From the Index of Dissimilarity analysis, we can see that children and middle-aged adults are correlated. This is not meaningful in the next steps of an age segregation analysis, since children generally have to live with their parents. The Index of Dissimilarity, which uses pairwise comparisons and is unaffected by groupings, but the pairings could obscure age segregation in other measurement approaches. As such, I combine the age groups of 35 / 0, 40 / 5, 45 / 10, and 50 / 15. While this is not perfect, it matches the lowest values of the Index of Dissimilarity between children and adults, 
# Paired Analysis
# calculates and saves stats for each year
run_analysis_year <- function(counts, age_groups,rdi, seg, suffix) {
  simpsons_rdi <- calculate_simpsons_rdi(counts, age_groups, ignore_cols)
  if (year == 2006) {
    # Remove census tract 5350612.01 with an RDI of 14.1666666666667 and a population of 51
    simpsons_rdi <- simpsons_rdi %>%
      filter(!(ctuid_2021 == "5350612.01"))
  }
  
  highest_lq_age_group <- calculate_highest_lq_age_group(counts, age_groups, ignore_cols, suffix)
  
  simpsons_rdi <- simpsons_rdi %>%
    left_join(highest_lq_age_group,
              by=c('ctuid_2021' = 'ctuid_2021'))
  
  rdi <- bind_rows(rdi, simpsons_rdi)
  
  index_of_seg <- calculate_index_of_seg(counts, age_groups, ignore_cols)
  index_of_seg$year <- year
  seg <- bind_rows(seg, index_of_seg)
  
  
  # HISTOGRAMS
  simpsons_rdi_histogram <- ggplot(simpsons_rdi, aes(x=index)) +
    geom_histogram(binwidth=0.1) +
    theme_minimal() +
    xlim(c(1,1.25))
  
  histogram_fname <- paste('./data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_histogram_', year, ".png", sep="")
  save_plot(simpsons_rdi_histogram, histogram_fname)
  
  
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
  
  map_fname = paste('./data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_percentile_map_', year, ".png", sep="")
  save_plot(p, map_fname)
  
  # map of index
  p <- ggplot(merged) +
    geom_sf(aes(fill=index),linetype=0) +
    theme_void() +
    scale_fill_viridis_c(option="magma") +
    # lims(fill=c(1, 1.25)) +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  
  map_fname = paste('./data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_map_', year, ".png", sep="")
  
  save_plot(p, map_fname)
  
  highest_lq_age_group <- census_tracts %>%
    right_join(highest_lq_age_group,
               by=c('CTUID' = 'ctuid_2021'))
  
  p <- ggplot(highest_lq_age_group) + 
    geom_point(aes(x = X,
                   y = Y,
                   colour=highest_lq_age_group),
               size=0.1) +
    coord_fixed(ratio=1) +
    theme_void() +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  map_fname = paste('./data/analysis/location_quotient_', suffix, '/census_tract_highest_lq_age_group_points', year, ".png", sep="")
  save_plot(p, map_fname)
  
  p <- ggplot(highest_lq_age_group) + 
    geom_sf(aes(fill=highest_lq_age_group),linetype=0) +
    # coord_fixed(ratio=1) +
    theme_void() +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  map_fname = paste('./data/analysis/location_quotient_', suffix, '/census_tract_highest_lq_age_group_polygons', year, ".png", sep="")
  save_plot(p, map_fname)
  return(list(rdi = rdi, seg = seg))
}


# RUN IT
census_tracts = read_sf('./data/boundaries/ct.gpkg')
centroids <- st_coordinates(st_centroid(st_geometry(census_tracts)))
census_tracts$X <- centroids[,1]
census_tracts$Y <- centroids[,2]

# create two sets of stat collectors for cohort analysis and paired analysis
cohort_collectors <- create_stat_collectors()
cohort_rdi <- cohort_collectors$rdi
cohort_seg <- cohort_collectors$seg
cohort_lq <- cohort_collectors$lq

paired_collectors <- create_stat_collectors()
paired_rdi <- paired_collectors$rdi
paired_seg <- paired_collectors$seg
paired_lq <- paired_collectors$lq

for (year in years) {
  counts_fname = paste('data/output/cohort_by_census_tract_adjusted/', year, '.csv', sep="")
  counts = read.csv(counts_fname,
                    colClasses=c("ctuid_2021" = "character"))
  
  # filter data using bin size of 5 to avoid outlier census tracts and artifacts from census tract adjustment
  counts <- counts %>% 
    replace(is.na(.), 0) %>%
    filter(pop_total >= 5)
  ignore_cols <- c('ctuid_2021', 'pop_total')
  
  # run cohort analysis
  cohort_counts <- counts
  names(cohort_counts) <- lapply(names(cohort_counts), calculate_cohort)
  cohorts <- names(cohort_counts)
  cohorts <- cohorts[! cohorts %in% ignore_cols]
  cohort_analysis = run_analysis_year(cohort_counts, cohorts, cohort_rdi, cohort_seg, "cohort")
  cohort_rdi <- cohort_analysis$rdi
  cohort_seg <- cohort_analysis$seg
  
  # run paired analysis
  names(counts) <- lapply(names(counts), calculate_age)
  grouping <- group_into_life_stages(counts, ignore_cols)
  counts <- grouping$counts
  age_groups <- grouping$age_groups
  paired_analysis = run_analysis_year(counts, age_groups,paired_rdi, paired_seg, "paired")
  paired_rdi <- paired_analysis$rdi
  paired_seg <- paired_analysis$seg
}


## all-year plots

suffix= "paired"
census_division_lookup = read.csv("./data/output/statistics/census_division/census_tract_census_division_lookup_table.csv",
                                  colClasses=c("ctuid_2021" = "character"))
rental_lookup = read.csv("./data/output/statistics/rental/census_tract_rental_lookup_table.csv",
                         colClasses=c("ctuid_2021" = "character"))
cohort_seg$age <- as.numeric(cohort_seg$year) - as.numeric(lapply(cohort_seg$age_group, substr, start=9, stop=12))
paired_seg$age <- as.numeric(as.factor(paired_seg$age_group))
make_longitudinal_plots <- function(rdi, seg, suffix) {
  write.csv(seg, paste("data/analysis/index_of_seg_", suffix, "/seg.csv", sep=""))
  write.csv(seg, paste("data/analysis/simpsons_rdi_", suffix, "/rdi.csv", sep=""))
  # Index of Seg Plot
  plot_index_of_seg <- ggplot(seg) +
    geom_line(aes(x=year, y = index, color=age_group)) +
    theme_minimal()
  save_plot(plot_index_of_seg, paste("data/analysis/index_of_seg_", suffix, "/index_of_seg_by_census_year.png", sep=""))
  
  if(suffix == 'cohort'){
    plot_index_of_seg <- ggplot(seg) +
      geom_line(aes(x=age, y = index, color=age_group)) +
      theme_minimal()
    save_plot(plot_index_of_seg, paste("data/analysis/index_of_seg_", suffix, "/index_of_seg_by_age.png", sep=""))
  }
  
  if(suffix == 'paired'){
    plot_index_of_seg <- ggplot(seg) +
      geom_line(aes(x=age, y = index, color=as.factor(year))) +
      theme_minimal()
    save_plot(plot_index_of_seg, paste("data/analysis/index_of_seg_", suffix, "/index_of_seg_by_age.png", sep=""))
  }

  
  # Simpson's RDI Plots
  # join rdi to census tracts
  rdi_sf <- rdi %>%
    left_join(census_tracts,
              by=c('ctuid_2021' = 'CTUID'))
  
  # Histogram overall
  histogram_all_years <- ggplot(rdi_sf, aes(index, colour=as.factor(year))) +
    geom_freqpoly(binwidth=0.1) +
    labs(x="Simpson's RDI", y="Count of Census Tracts", colour="Census Year") +
    theme_minimal()
  histogram_all_years_fname <- paste('data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_histogram_all_years.png', sep="")
  save_plot(histogram_all_years, histogram_all_years_fname)
  # 
  # # Histogram by CD 
  # histogram_cd <- ggplot(rdi_sf, aes(index, colour=as.factor(year))) +
  #   geom_freqpoly(binwidth=0.01) +
  #   facet_wrap(~geo_title) +
  #   theme_minimal()
  # histogram_cd_fname <- paste('data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_histogram_all_years_census_division.png', sep="")
  # save_plot(histogram_cd, histogram_cd_fname)
  
  # Boxplot facet year
  boxplot <- ggplot(rdi_sf, aes(x=as.factor(year), y=index)) +
    geom_boxplot() +
    theme_minimal()
  save_plot(boxplot, paste("data/analysis/simpsons_rdi_", suffix, '/simpsons_rdi_', suffix, '_boxplot_years.png', sep=""))
  
  # Boxplot facet max lq
  boxplot <- ggplot(rdi_sf, aes(x=as.factor(year), y=index)) +
    geom_boxplot() +
    facet_wrap(~highest_lq_age_group) +
    # labs(title="Simpson's RDI of Census Tracts by Highest LQ Age Group") +
    theme_minimal()
  save_plot(boxplot, paste("data/analysis/simpsons_rdi_", suffix, '/simpsons_rdi_', suffix, '_boxplot_highest_lq_age_group.png', sep=""))
  # 
  # # Characteristics
  # for (characteristic in characteristics) {
  #   scatterplot = ggplot(rdi_sf, aes_string(x=characteristic, y="index", colour='geo_title')) +
  #     geom_point() +
  #     facet_grid(~year) +
  #     theme_minimal()
  #   scatterplot_fname = paste('data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_scatterplot_', characteristic, ".png", sep="")
  #   save_plot(scatterplot, scatterplot_fname)
  # }
  
  rdi_percentiles <- rdi_sf
  # 
  # for (characteristic in characteristics) {
  #   rdi_percentiles[[characteristic]] <- percent_rank((rdi_percentiles[[characteristic]]))
  #   scatterplot = ggplot(rdi_percentiles, aes_string(x=characteristic, y="rdi_in_year_percentile", colour='geo_title')) +
  #     geom_point() +
  #     facet_grid(~year) +
  #     theme_minimal()
  #   scatterplot_fname = paste('data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_percentile_scatterplot_', characteristic, ".png", sep="")
  #   save_plot(scatterplot, scatterplot_fname)
  # }
  
  # MAP RDI
  all_years_map <- ggplot(rdi_sf) + 
    # geom_sf(aes(fill=rdi_in_year_percentile),linetype=0) +
    geom_point(aes(x=X, y=Y, color=rdi_in_year_percentile),
               size=0.1) +
    facet_wrap(~year) +
    # labs(fill="In-Year Percentile of Simpson's RDI") +
    labs(colour="In-Year Percentile of Simpson's RDI") +
    theme_void() +
    coord_fixed(ratio=1) +
    scale_color_viridis_c() +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  all_years_map_fname <- paste('data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_percentile_map_all_years.png',sep="")
  save_plot(all_years_map, all_years_map_fname)
  
  p <- ggplot(rdi_sf) + 
    geom_point(aes(x = X,
                   y = Y,
                   colour=highest_lq_age_group),
               size=0.1) +
    facet_wrap(~year) +
    theme_void() +
    coord_fixed(ratio=1) +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  
  map_fname = paste('./data/analysis/location_quotient_', suffix, '/census_tract_highest_lq_age_group_all_years_point.png', sep="")
  save_plot(p, map_fname)
  
  
  p <- ggplot(rdi_sf) + 
    geom_sf(aes(fill=highest_lq_age_group)) +
    facet_wrap(~year) +
    theme_void() +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  
  map_fname = paste('./data/analysis/location_quotient_', suffix, '/census_tract_highest_lq_age_group_all_years_polygon.png', sep="")
  save_plot(p, map_fname)
  
  all_years_map <- ggplot(rdi_sf) + 
    # geom_sf(aes(fill=index),linetype=0) +
    geom_point(aes(x=X, y=Y, color=index),
               size=0.1) +
    facet_wrap(~year) +
    # labs(fill="Simpson's RDI") +
    labs(colour="Simpson's RDI") +
    theme_void() +
    # lims(fill=c(1, 1.25)) +
    scale_color_viridis_c(option="magma") +
    theme(axis.text.x = element_blank(),
          axis.text.y = element_blank())
  all_years_map_fname <- paste('data/analysis/simpsons_rdi_', suffix, '/simpsons_rdi_', suffix, '_map_all_years.png', sep="")
  save_plot(all_years_map, all_years_map_fname)
}

make_longitudinal_plots(paired_rdi, paired_seg, "paired")  
make_longitudinal_plots(cohort_rdi, cohort_seg, "cohort")  
