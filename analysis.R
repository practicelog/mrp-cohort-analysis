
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
library(cowplot)
library(ggforce)

years <- c(
  1986,
  1991,
  1996,
  2001,
  2006,
  2011,
  2016,
  2021)

characteristics = c("commute_non_auto","commute_walk","recent_migrants_outside_canada","non_movers","single_detached","non_family_hhlds","rental","dwell_bedrooms_0_to_1","pop_density_per_km","dwell_density_per_km")

save_plot <- function(p, fname, width = 2700, height = 1800) {
  png(filename=fname, width = width, height = height, units = "px", res=300)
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
  
  grouped_df$age_20_24 = counts$`Age 20-24`
  grouped_df$age_25_34 = counts$`Age 25-29` + counts$`Age 30-34`
  grouped_df$age_35_54_and_0_19 = counts$`Age 0-4`+ 
    counts$`Age 5-9`+ 
    counts$`Age 10-14`+ 
    counts$`Age 15-19`+ 
    counts$`Age 35-39`+ 
    counts$`Age 40-44`+
    counts$`Age 45-49`+ 
    counts$`Age 50-54`
  grouped_df$age_55_69 = counts$`Age 55-59` + 
    counts$`Age 60-64` + 
    counts$`Age 65-69`
  grouped_df$age_70_84 = counts$`Age 70-74`+
    counts$`Age 75-79` + 
    counts$`Age 80-84`
  grouped_df$age_85_plus = counts$age_85_plus
  age_groups <- names(grouped_df)
  age_groups <- age_groups[! age_groups %in% ignore_cols]
  return(list(counts=grouped_df, age_groups=age_groups))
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

calculate_lqs <- function(counts, ignore_cols, suffix) {
  lq <- counts
  age_groups <- names(counts)[!names(counts) %in% ignore_cols]
  # Location quotient = (group in ct / ct) / (group in cma / cma)
  for (cohort in age_groups) {
    lq[[cohort]] = ((counts[[cohort]] / counts[['pop_total']]) / (sum(counts[[cohort]]) / sum(counts[['pop_total']])))
  }
  # lq_long <- stack(lq, select = age_groups)
  # lq_long <-reshape(lq,
  #                   direction="wide",
  #                   varying=age_groups)
  
  lq_long <- melt(lq, id.vars=ignore_cols, measure.vars = age_groups)
  lq_long <- lq_long %>% mutate(variable = as.character(variable))
  write.csv(lq_long, paste("./data/analysis/location_quotient_", suffix, "/location_quotients_", year, ".csv", sep=""))
  
  lq_hist <- ggplot(lq_long) +
    geom_histogram(aes(x=value),
                   binwidth=0.2) + 
    xlim(c(0,4)) +
    facet_wrap(~variable) +
    theme_minimal()
  
  fname <- paste("./data/analysis/location_quotient_", suffix, "/location_quotients_histogram", year, ".png", sep="")
  save_plot(lq_hist, fname)

  lq_boxplot <- ggplot(lq_long) +
    geom_boxplot(aes(x=variable, y=value)) + 
    theme_minimal()
  
  fname <- paste("./data/analysis/location_quotient_", suffix, "/location_quotients_boxplot", year, ".png", sep="")
  save_plot(lq_boxplot, fname)
  
  return(lq_long)
}

## Calculations
# Stat collectors hold data from all years
create_stat_collectors <- function() {
  seg <- data.frame(matrix(nrow = 0, ncol = 3))
  names(seg) <- c("year","age_group", "index")
  seg <- seg %>% mutate(age_group = as.character(age_group))
  
  lq <- data.frame(matrix(nrow=0, ncol= 5))
  names(lq) <- c("ctuid_2021", "pop_total", "variable", "value", "year")
  lq <- lq %>% mutate(ctuid_2021 = as.character(ctuid_2021),
                      variable = as.character(variable))
  
  return(list(seg = seg, lq=lq))
}

# ------------------------------------------------------------------------------

# Index of Dissimilarity
# $D(AgeGroup_x, AgeGroup_y) = 0.5 * \sum_{Neighbourhood_i}{\big{|}{\frac{x_i}{X} - \frac{y_i}{Y}}\big{|}} * 100$
# code below is commented out for efficiency
# ------------------------------------------------------------------------------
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
  if(!((year == 1991) | (year == 1986))) {
    paired_counts = counts
    names(paired_counts) <- lapply(names(paired_counts), calculate_age)
    group_paired_counts <- group_into_life_stages(paired_counts, ignore_cols)
    paired_counts <- group_paired_counts$counts
    run_dissimilarity_analysis_year(paired_counts, year, ignore_cols, 'paired')
  }
}

#-------------------------------------------------------------------------------
# From the Index of Dissimilarity analysis, we can see that children and middle-aged adults are correlated. This is not meaningful in the next steps of an age segregation analysis, since children generally have to live with their parents. The Index of Dissimilarity, which uses pairwise comparisons and is unaffected by groupings, but the pairings could obscure age segregation in other measurement approaches. As such, I combine the age groups of 35 / 0, 40 / 5, 45 / 10, and 50 / 15. While this is not perfect, it matches the lowest values of the Index of Dissimilarity between children and adults, 
# calculates and saves stats for each year
run_analysis_year <- function(counts, age_groups, seg, lq, suffix) {
  highest_lq_age_group <- calculate_highest_lq_age_group(counts, age_groups, ignore_cols, suffix)
  in_year_lq <- calculate_lqs(counts, ignore_cols, suffix)
  in_year_lq$year <- year
  
  lq <- bind_rows (lq, in_year_lq)
  
  index_of_seg <- calculate_index_of_seg(counts, age_groups, ignore_cols)
  index_of_seg$year <- year
  seg <- bind_rows(seg, index_of_seg)
  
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
  return(list(seg = seg, lq = lq))
}

# RUN IT
census_tracts = read_sf('./data/boundaries/ct.gpkg')
centroids <- st_coordinates(st_centroid(st_geometry(census_tracts)))
census_tracts$X <- centroids[,1]
census_tracts$Y <- centroids[,2]

# create two sets of stat collectors for cohort analysis and paired analysis
cohort_collectors <- create_stat_collectors()
cohort_seg <- cohort_collectors$seg
cohort_lq <- cohort_collectors$lq

paired_collectors <- create_stat_collectors()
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
  cohort_analysis = run_analysis_year(cohort_counts, cohorts, cohort_seg, cohort_lq, "cohort")
  cohort_seg <- cohort_analysis$seg
  cohort_lq <- cohort_analysis$lq
  
  # run paired analysis
  if((!((year == 1991) | (year == 1986)))){
    names(counts) <- lapply(names(counts), calculate_age)
    grouping <- group_into_life_stages(counts, ignore_cols)
    counts <- grouping$counts
    age_groups <- grouping$age_groups
    paired_analysis = run_analysis_year(counts, age_groups, paired_seg, paired_lq, "paired")
    paired_seg <- paired_analysis$seg
    paired_lq <- paired_analysis$lq
  }
}


## all-year plots

suffix= "paired"
census_division_lookup = read.csv("./data/output/statistics/census_division/census_tract_census_division_lookup_table.csv",
                                  colClasses=c("ctuid_2021" = "character"))
rental_lookup = read.csv("./data/output/statistics/rental/census_tract_rental_lookup_table.csv",
                         colClasses=c("ctuid_2021" = "character"))
cohort_seg$age <- as.numeric(cohort_seg$year) - as.numeric(lapply(cohort_seg$age_group, substr, start=9, stop=12))
cohort_lq$age <- as.numeric(cohort_lq$year) - as.numeric(lapply(cohort_lq$variable, substr, start=9, stop=12))

paired_seg$age <- as.numeric(as.factor(paired_seg$age_group))
paired_lq$age <- as.numeric(as.factor(paired_lq$variable))

write.csv(cohort_seg, paste("data/analysis/index_of_seg_cohort/seg.csv", sep=""))
write.csv(cohort_lq, paste("data/analysis/location_quotient_cohort/lq.csv", sep=""))

write.csv(paired_seg, paste("data/analysis/index_of_seg_paired/seg.csv", sep=""))
write.csv(paired_lq, paste("data/analysis/location_quotient_paired/lq.csv", sep=""))

make_longitudinal_plots <- function(seg, lq, suffix) {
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
  
  lq_group_hist <- ggplot(lq) +
    geom_histogram(aes(x=value),
                   binwidth=0.2) +
    facet_grid(variable ~ year) +
    xlim(c(0,4)) +
    theme_minimal()
  
  save_plot(lq_group_hist, paste("data/analysis/location_quotient_", suffix, "/lq_group_histogram.png", sep=""))
  
  lq_all_hist <- ggplot(lq) +
    geom_histogram(aes(x=value),
                   binwidth=0.2) +
    facet_wrap(~year) +
    xlim(c(0,4)) +
    theme_minimal()
  
  save_plot(lq_all_hist, paste("data/analysis/location_quotient_", suffix, "/lq_all_histogram.png", sep=""))
}

make_longitudinal_plots(paired_seg, paired_lq, "paired")  
make_longitudinal_plots(cohort_seg, cohort_lq, "cohort")


# Classification
# my hero: https://timogrossenbacher.ch/bivariate-maps-with-ggplot2-and-sf/

LQ_BREAKS <- list(low= 0.9, high=1.2)

classify_lq <- function(x) {
  class = ""
  if(x < LQ_BREAKS$low) {
    class = "0 < LQ < 0.8"
  } else if (x > LQ_BREAKS$high) {
    class = "1.2 < LQ"
  } else {
    class = "0.8 < LQ < 1.2"
  }
  return(class)
}

lq_this <- cohort_lq
lq_this$lq_class <- sapply(lq_this$value, classify_lq)
# write.csv(lq_this, "data/analysis/svm/in-year-classification.csv")

# make a copy of lq to merge later
lq_next <- lq_this

# create newly named year columns in this year's LQ for clarity
lq_this$this_year <- lq_this$year
lq_this$next_year <- lq_this$year + 5

# match census tracts between years
lq_merged <- left_join(lq_this, lq_next,
                       by=join_by(ctuid_2021 == ctuid_2021, 
                                  variable==variable,
                                  next_year == year),
                       suffix=c('.this', '.next')
                   )

bivariate_color_scale_lookup <- tibble(
  "1.2 < LQ - 1.2 < LQ" = "#3F2949", # high first lq, high second lq
  "0.8 < LQ < 1.2 - 1.2 < LQ" = "#435786",
  "0 < LQ < 0.8 - 1.2 < LQ" = "#4885C1", # low first lq, high second lq
  "1.2 < LQ - 0.8 < LQ < 1.2" = "#77324C",
  "0.8 < LQ < 1.2 - 0.8 < LQ < 1.2" = "#806A8A", # medium first lq, medium second lq
  "0 < LQ < 0.8 - 0.8 < LQ < 1.2" = "#89A1C8",
  "1.2 < LQ - 0 < LQ < 0.8" = "#AE3A4E", # high first lq, low second lq
  "0.8 < LQ < 1.2 - 0 < LQ < 0.8" = "#BC7C8F",
  "0 < LQ < 0.8 - 0 < LQ < 0.8" = "#CABED0" # low first lq, low second lq
) %>%
  gather("lq_class", "lq_class_fill")

lq_merged$lq_class <- paste(lq_merged$lq_class.this, "-", lq_merged$lq_class.next)
lq_merged <- left_join(lq_merged, bivariate_color_scale_lookup,
                       by="lq_class")

write.csv(lq_merged, "data/analysis/svm/year_to_year_classification.csv")
# 
# merge with spatial data
lq_merged <- census_tracts %>%
  right_join(lq_merged,
             by=c('CTUID' = 'ctuid_2021'))

# bivariate_color_scale <- bivariate_color_scale_lookup %>%
#   separate(lq_class, into=c('BaseYear', "NextYear"), sep=" - ") %>%
#   mutate(BaseYear = as.integer(BaseYear),
#          NextYear = as.integer(NextYear))

bivariate_color_scale <- bivariate_color_scale_lookup %>%
  separate(lq_class, into=c('BaseYear', "NextYear"), sep=" - ")
# 
# # COHORT ANALYSIS IN YEAR
# ------------------------------------------------------------------------------
# base_year = 2016
# cohort = "b. 1992_1996"
# 
# cohorts = unique(lq_merged$variable)
#   
# for (base_year in years) {
#   for (cohort in cohorts) {
#     next_year = base_year + 5
#     base_age = base_year - as.numeric(substr(cohort, 9, 12))
#     next_age = base_age + 5
#     
#     lq <- lq_merged %>%
#       filter(this_year == base_year & variable == cohort)
#     
#     map_title = paste(
#       "Location Quotient Change for Cohort ", cohort,
#       " from ", base_year, "-", next_year, 
#       sep=""
#     )
#     map_subtitle = paste("From age ", base_age, "-", base_age + 4,
#                          " to ", next_age, "-", next_age + 4, sep="")
#     
#     lq_bivariate <- ggplot(lq) +
#       geom_sf(aes(fill=lq_class_fill)) +
#       scale_fill_identity() +
#       labs(title=map_title,
#            subtitle= map_subtitle) +
#       theme_void()
#     
#     legend <- ggplot() +
#       geom_tile(data=bivariate_color_scale,
#                 mapping= aes(
#                   x=BaseYear,
#                   y=NextYear,
#                   fill=lq_class_fill)
#       ) +
#       # labs(x=c("Low", "Even", "High"),
#       #      y=c("Low", "Even", "High")) +
#       theme(axis.title = element_text(size = 6),
#             axis.text.x = element_text(angle=90))+
#       scale_fill_identity() +
#       coord_fixed()
#     
#     plot <- ggdraw() +
#       draw_plot(lq_bivariate, 0,0,1,1) +
#       draw_plot(legend, 0.05, 0.05, 0.25, 0.25)
#     
#     fname <- paste("data/analysis/svm/classification_bivariate_maps/lq_change_", 
#                    substr(cohort, 4, 12), "_from_", base_year, "_to_", next_year, ".png", sep="")
#     
#     save_plot(plot, fname)
#   }
# }
# ------------------------------------------------------------------------------
# Illustrative Example
example_lq <- lq_merged %>%
  filter((variable == 'b. 1967_1971') & (this_year == 1991))

## LQ plots
example_lq_plot <- ggplot(example_lq) +
  geom_sf(aes(fill = value.this)) +
  scale_fill_viridis_c(limits = c(0, 2),) +
  labs(fill="Location Quotient (up to 2)",
       title="1991, age 20-24") +
  theme_void()

save_plot(example_lq_plot, "data/analysis/svm/lq_example/lq_1967_in_1991.png")

example_lq_plot <- ggplot(example_lq) +
  geom_sf(aes(fill = value.next)) +
  scale_fill_viridis_c(limits = c(0, 2),) +
  labs(fill="Location Quotient (up to 2)",
       title="1996, age 25-29") +
  theme_void()
save_plot(example_lq_plot, "data/analysis/svm/lq_example/lq_1967_in_1996.png")

## LQ Classification Plots
example_lq_plot <- ggplot(example_lq) +
  geom_sf(aes(fill = as.factor(lq_class.this))) +
  # scale_fill_viridis_b(option="magma") +
  labs(fill="Location Quotient Class",
       title="1991, age 20-24") +
  theme_void()

save_plot(example_lq_plot, "data/analysis/svm/lq_example/lq_class_1967_in_1991.png")

example_lq_plot <- ggplot(example_lq) +
  geom_sf(aes(fill = as.factor(lq_class.next))) +
  # scale_fill_viridis_b(option="magma") +
  labs(fill="Location Quotient Class",
       title="1996, age 25-29") +
  theme_void()
save_plot(example_lq_plot, "data/analysis/svm/lq_example/lq_class_1967_in_1996.png")

# values=rescale(c(0,1,2), to=c(0,1))

# LQ Cohort Interpretation

make_focused_lq_maps <- function(focused_cohorts, group_name) {
  focused_lq <- lq_merged %>%
    filter((variable %in% focused_cohorts))
  
  focused_lq$age.cieling = sprintf("%02d", (focused_lq$age.this + 4))
  focused_lq$age.floor = sprintf("%02d", focused_lq$age.this)
  focused_lq$age.cieling.next = sprintf("%02d", (focused_lq$age.this + 9))
  focused_lq$age.floor.next = sprintf("%02d", (focused_lq$age.this + 5))
  
  focused_lq$age_label = paste("Age ", focused_lq$age.floor, "-", focused_lq$age.cieling, 
                               " to ", focused_lq$age.floor.next, "-", focused_lq$age.cieling.next, sep="")
  
  focused_map <- ggplot(focused_lq) +
    geom_sf(aes(fill=lq_class_fill)) +
    facet_grid(age_label~variable) +
    scale_fill_identity() +
    theme_void()
  
  # https://abraver.github.io/usefulRstuff/posts/paginate_faceted_graphs/
  
  paged_focused_map <- focused_map +
    facet_grid_paginate(age_label~variable,
                        nrow=2, ncol=3, page=1)
  
  plot_pages = n_pages(paged_focused_map)
  
  for(i in 1:plot_pages) {
    one_page <- focused_map +
      facet_grid_paginate(age_label~variable,
                          nrow=2, ncol=3, page=i)
    save_plot(one_page, paste("data/analysis/svm/cohorts_study/", group_name, "_", i, ".png", sep=""))
  }
}

early_adulthood_cohorts = c('b. 1962_1966', 'b. 1972_1976', 'b. 1982_1986')
late_adulthood_cohorts = c('b. 1927_1931', 'b. 1937_1941', 'b. 1947_1951')
recent_childhood_cohorts = c('b. 1992_1996', 'b. 1997_2001', 'b. 2002_2006')

make_focused_lq_maps(early_adulthood_cohorts, 'early_adulthood')
make_focused_lq_maps(late_adulthood_cohorts, 'late_adulthood')
make_focused_lq_maps(recent_childhood_cohorts, 'recent_childhood')
# CHARACTERISTICS ANALYSIS
# lq_merged[,characteristics] <- NA
# # merge with "next year's" census tract characteristics
# for (year in years) {
#   
#   year = 2016
#   characteristic_df <- read.csv(paste('data/output/ct_characteristics/ct_characteristic_rates_census_tract_', year, ".csv", sep=""),
#                               colClasses=c("ctuid_2021" = "character"))
#   characteristic_df$CTUID = characteristic_df$ctuid_2021
#   characteristic_df <- characteristic_df[,!names(characteristic_df) %in% c('ctuid_2021')]
#   characteristic_df$next_year = year
#   lq_merged <- rows_upsert(lq_merged, characteristic_df, by=c("CTUID", "next_year"))
# }
# # df3 <- anti_join(df1, df2, by = "y") %>% bind_rows(df2)
# # fascinating https://stackoverflow.com/questions/35637135/left-join-two-data-frames-and-overwrite

