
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
library(comprehenr)
library(GGally)
library(forcats)
library(data.table)
library(scales)
# fix: replace counts with "data/output/all_adjusted_cohort_counts_ct.csv"
# ------------------------------------------------------------------------------
#                                   RUN OPTIONS
# ------------------------------------------------------------------------------
TURN_OFF_PLOTS = FALSE

RUN_INDEX_OF_DISSIMILARITY = FALSE
RUN_INDEX_OF_SEGREGATION = FALSE
RUN_LQ = FALSE
RUN_LQ_CHANGE = FALSE 

PLOT_LQ_CHANGE_ALL_YEARS = FALSE
RUN_LQ_CHANGE_CASE_STUDIES = TRUE
RUN_COHORT_STUDY = FALSE
RUN_CHARACTERISTIC_CORRELATIONS = FALSE
RUN_LQ_FREQ_PLOTS = FALSE
RUN_DESCRIPTIVE_GRAPHS = TRUE

# all of these require RUN_LQ_CHANGE
if(PLOT_LQ_CHANGE_ALL_YEARS | RUN_LQ_CHANGE_CASE_STUDIES | RUN_COHORT_STUDY | RUN_CHARACTERISTIC_CORRELATIONS | RUN_LQ_FREQ_PLOTS) {
  RUN_LQ_CHANGE = TRUE
}


# RUN_LQ_CHANGE requires RUN_LQ = TRUE
if(RUN_LQ_CHANGE) {
  RUN_LQ = TRUE
}

RUN_HIGHEST_LQ = FALSE # deprecated
RUN_LQ = FALSE
RUN_LQ_CHANGE = FALSE 


# ------------------------------------------------------------------------------
#                                     PARAMETERS
# ------------------------------------------------------------------------------
YEARS <- c(
  1986,
  1991,
  1996,
  2001,
  2006,
  2011,
  2016,
  2021)

group1 = c('b. 1987_1991' , 'b. 1992_1996' , 'b. 1997_2001')
group2 = c('b. 1967_1971' , 'b. 1972_1976' , 'b. 1977_1981')
group3 = c('b. 1947_1951' , 'b. 1952_1956' , 'b. 1957_1961')
group4 = c('b. 1927_1931' , 'b. 1932_1936' , 'b. 1937_1941')

USE_CHARACTERISTICS = c(
  "commute_non_auto",
  # "commute_walk",
  # "recent_migrants_outside_canada",
  # "non_movers",
  "single_detached",
  # "non_family_hhlds",
  "rental",
  # "dwell_bedrooms_0_to_1",
  # "pop_density_per_km",
  "pop_density_per_km_0_1"
  # "dwell_density_per_km"
  )

CENSUS_TRACTS = read_sf('./data/boundaries/ct.gpkg')
centroids <- st_coordinates(st_centroid(st_geometry(CENSUS_TRACTS)))
CENSUS_TRACTS$X <- centroids[,1]
CENSUS_TRACTS$Y <- centroids[,2]

IGNORE_COLS <- c('ctuid_2021', 'pop_total')

LQ_BREAKS <- list(low= 0.9, high=1.1)

# ------------------------------------------------------------------------------
#                                GENERIC FUNCTIONS
# ------------------------------------------------------------------------------

read_counts <- function(year) {
  counts_fname = paste('data/output/cohort_by_census_tract_adjusted/', year, '.csv', sep="")
  counts = read.csv(counts_fname,
                    colClasses=c("ctuid_2021" = "character"))
  counts <- counts %>% 
    replace(is.na(.), 0) %>%
    filter(pop_total >= 5)
  # pop_total is filtered to above 5 to reduce outliers that are artifacts 
  # of the census tract adjustment process using the CLCTD
  
  return(counts)
}

read_characteristics <- function() {
  characteristics = read.csv('data/output/all_rates_census_tract_characteristics.csv',
                             colClasses=c("ctuid_2021" = "character"))
  characteristics <- characteristics %>% 
    replace(is.na(.), 0)
  characteristics$pop_density_per_km_0_1 = characteristics$pop_density_per_km / max(characteristics$pop_density_per_km)
  return(characteristics)
}

save_plot <- function(p, fname, width = 2700, height = 1800) {
  png(filename=fname, width = width, height = height, units = "px", res=300)
  plot(p)
  dev.off()
}

# Stat collectors hold data from all years
create_stat_collectors <- function() {
  seg <- data.frame(matrix(nrow = 0, ncol = 3))
  names(seg) <- c("year","age_group", "index")
  seg <- seg %>% mutate(age_group = as.character(age_group))
  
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
#                           COHORT AND YEAR FUNCTIONS
# ------------------------------------------------------------------------------
last_four_char_year <- function(x) {
  return(substr(x, nchar(x) - 4 + 1, nchar(x)))
}

add_age_column <- function(data) {
  data$birth_year_cieling <- sapply(data$age_group, last_four_char_year)
  data$birth_year_cieling <- as.numeric(data$birth_year_cieling)
  data$age <- data$year - data$birth_year_cieling 
      # the floor age ({0, 5, ...} for {0-4, 5-9, ...})
  data <- data[,!names(data) %in% c('birth_year_cieling')]
  data$age_group <- gsub("_", "-", data$age_group)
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

group_into_life_stages <- function(counts, ignore_cols=IGNORE_COLS) {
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
  
  grouped_df$`Age 20-24` = counts$`Age 20-24`
  grouped_df$`Age 25-34` = counts$`Age 25-29` + counts$`Age 30-34`
  grouped_df$`Age 35-54 and 0-19` = counts$`Age 0-4`+ 
    counts$`Age 5-9`+ 
    counts$`Age 10-14`+ 
    counts$`Age 15-19`+ 
    counts$`Age 35-39`+ 
    counts$`Age 40-44`+
    counts$`Age 45-49`+ 
    counts$`Age 50-54`
  grouped_df$`Age 55-69` = counts$`Age 55-59` + 
    counts$`Age 60-64` + 
    counts$`Age 65-69`
  grouped_df$`Age 70-84` = counts$`Age 70-74`+
    counts$`Age 75-79` + 
    counts$`Age 80-84`
  grouped_df$`Age 85+` = counts$age_85_plus
  age_groups <- names(grouped_df)
  age_groups <- age_groups[! age_groups %in% ignore_cols]
  return(grouped_df)
}

# ------------------------------------------------------------------------------
#                           INDEX OF DISSIMILARITY
# ------------------------------------------------------------------------------
run_dissimilarity_analysis_year <- function (counts, year, suffix, ignore_cols=IGNORE_COLS) {
  age_groups <- names(counts)
  age_groups <- age_groups[! age_groups %in% ignore_cols]
  
  M <- matrix(,
              nrow=length(age_groups),
              ncol=length(age_groups),
              dimnames=list(age_groups,age_groups)
  )
  # CALCULATION
  # $D(AgeGroup_x, AgeGroup_y) = 0.5 * 
  # \sum_{Neighbourhood_i}
  #     {\big{|}
  #         {\frac{x_i}{X} - \frac{y_i}{Y}}
  #     \big{|}} * 100$

  for (colX in age_groups) {
    for (colY in age_groups) {
      X <- counts[colX] / sum(counts[colX])
      Y <- counts[colY] / sum(counts[colY])
      index_XY <- 0.5 * sum(abs(X - Y))
      M[colX, colY] <- index_XY
    }
  }
  
  # Save dissimilarity matrix for year
  dissimilarity_fname <- paste('data/analysis/index_of_dissimilarity_', suffix, '/dissimilarity_', year, '.csv', sep="")
  write.csv(M, file=dissimilarity_fname)
  
  if(!TURN_OFF_PLOTS) {
    # Plot Dissimilarity Matrix
    M <- round(M, 2)
    M_df <- melt(M)
    dissimilarity_plot <- ggplot(M_df, aes(x=Var1, y=Var2, fill=value, label=value)) +
      geom_raster() +
      geom_text() +
      # scale_fill_gradient(low='white', high='black') +
      labs(x='Age Group',
           y= 'Age Group',
           title = paste('Index of Dissimilarity for ', year, " (", 
                         str_to_title(str_replace_all(str_replace_all(suffix, "_", " "), "cohort", "5-Year Age Group")), ")", sep=""),
           fill = 'Index'
      ) +
      lims(fill=c(0,0.51)) +
      theme_minimal() +
      theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust=1))
    dissimilarity_plot_fname <- paste('data/analysis/index_of_dissimilarity_', suffix, '/dissimilarity_', year, '.png', sep="")
    save_plot(dissimilarity_plot, dissimilarity_plot_fname)
  }
}

if(RUN_INDEX_OF_DISSIMILARITY) {
  for (year in YEARS) {
    counts <- read_counts(year)

    # cohort ID
    cohort_counts = counts
    names(cohort_counts) <- lapply(names(cohort_counts), calculate_age_cohort)
    run_dissimilarity_analysis_year(cohort_counts, year, 'cohort')
    
    # broader_age_group ID, only for years with all the age groups
    if(!((year == 1991) | (year == 1986))) {
      broader_age_group_counts = counts
      names(broader_age_group_counts) <- lapply(names(broader_age_group_counts), calculate_age)
      broader_age_group_counts <- group_into_life_stages(broader_age_group_counts)
      run_dissimilarity_analysis_year(broader_age_group_counts, year, 'broader_age_group')
    }
  }
}

# ------------------------------------------------------------------------------
#                           INDEX OF SEGREGATION
# ------------------------------------------------------------------------------
calculate_index_of_seg <- function(counts, suffix, ignore_cols = IGNORE_COLS) {
  age_groups = names(counts)[!names(counts) %in% ignore_cols]
  index_of_seg_terms <- counts[,!names(counts) %in% ignore_cols]
  for(cohort in age_groups) {
    # cohort prop - everyone else prop
    index_of_seg_terms[[cohort]] <- 0.5 *(abs((counts[[cohort]] / sum(counts[[cohort]]) - ((counts$pop_total - counts[[cohort]]) / (sum(counts$pop_total) - sum(counts[[cohort]]))))))
  }
  
  index_of_seg_list <- colSums(index_of_seg_terms)
  index_of_seg <- data.frame(age_group=age_groups,
                             index = index_of_seg_list)
  index_of_seg_fname <- paste("./data/analysis/index_of_seg_", suffix, "/index_of_seg_", year, ".csv", sep="")
  write.csv(index_of_seg, index_of_seg_fname)
  return(index_of_seg)
}

run_seg_analysis_year <- function(counts, collector, suffix, ignore_cols= IGNORE_COLS) {
  index_of_seg <- calculate_index_of_seg(counts, suffix, ignore_cols)
  index_of_seg$year <- year
  collector <- bind_rows(collector, index_of_seg)
  return(collector)
}

if(RUN_INDEX_OF_SEGREGATION){
  # create two sets of stat collectors for cohort analysis and broader_age_group analysis
  cohort_collectors <- create_stat_collectors()
  cohort_seg <- cohort_collectors$seg
  
  broader_age_group_collectors <- create_stat_collectors()
  broader_age_group_seg <- broader_age_group_collectors$seg

  for (year in YEARS) {
    counts <- read_counts(year)
    # run cohort analysis
    cohort_counts <- counts
    names(cohort_counts) <- lapply(names(cohort_counts), calculate_cohort)
    cohort_seg = run_seg_analysis_year(counts=cohort_counts,
                                         collector=cohort_seg, 
                                         suffix="cohort")
    
    # run broader_age_group analysis
    if((!((year == 1991) | (year == 1986)))){
      names(counts) <- lapply(names(counts), calculate_age)
      counts <- group_into_life_stages(counts)
      broader_age_group_seg = run_seg_analysis_year(counts=counts, 
                                           collector=broader_age_group_seg, 
                                           suffix="broader_age_group")
    }
  }
  
  cohort_seg <- add_age_column(data=cohort_seg)
  broader_age_group_seg$age <- as.factor(broader_age_group_seg$age_group)
  broader_age_group_seg <- broader_age_group_seg %>%
    mutate(age_group = 
             factor(age_group,
                    c("Age 20-24",
                   "Age 25-34",
                   "Age 35-54 and 0-19",
                   "Age 55-69", 
                   "Age 70-84",
                   "Age 85+"
                   )
                   )
           )
  write.csv(cohort_seg, paste("data/analysis/index_of_seg_cohort/seg.csv", sep=""))
  write.csv(broader_age_group_seg, paste("data/analysis/index_of_seg_broader_age_group/seg.csv", sep=""))
  
  if(!TURN_OFF_PLOTS){
      # Index of Seg Plot
    # plot_index_of_seg <- ggplot(cohort_seg) +
    #   geom_line(aes(x=year, y = index, color=age_group)) +
    #   theme_minimal()
    # save_plot(plot_index_of_seg, paste("data/analysis/index_of_seg_cohort/index_of_seg_by_census_year.png", sep=""))

    # plot_index_of_seg <- ggplot(broader_age_group_seg) +
    #   geom_line(aes(x=year, y = index, color=age_group)) +
    #   theme_minimal()
    # save_plot(plot_index_of_seg, paste("data/analysis/index_of_seg_broader_age_group/index_of_seg_by_census_year.png", sep=""))
    # 
    # Cohort by age
    plot_index_of_seg <- ggplot(cohort_seg) +
      geom_line(aes(x=age, y = index, color=age_group)) +
      labs(color="Cohort Birth Year", x="Age of Cohort", y="Index of Segregation") +
      scale_x_continuous(breaks=c(0,20,40,60,80,100)) +
      theme_minimal()
    save_plot(plot_index_of_seg, paste("data/analysis/index_of_seg_cohort/index_of_seg_by_age.png", sep=""))

      

    # broader_age_group by age
    # https://www.r-bloggers.com/2024/06/how-to-avoid-empty-line-charts/#google_vignette
      plot_index_of_seg <- ggplot(broader_age_group_seg,
                                  aes(x = age_group, y = index)) +
        geom_line(aes(group=year, color=as.factor(year))) +
        labs(x="Broader Age Group", y = "Index of Segregation", color="Census Year") +
        theme_minimal()
      save_plot(plot_index_of_seg, paste("data/analysis/index_of_seg_broader_age_group/index_of_seg_by_age.png", sep=""))
  }
}


# ------------------------------------------------------------------------------
#                           LOCATION QUOTIENT
# ------------------------------------------------------------------------------
calculate_lqs <- function(counts, suffix, ignore_cols=IGNORE_COLS) {
  lq <- counts
  age_groups <- names(counts)[!names(counts) %in% ignore_cols]
  # Location quotient = (group in ct / ct) / (group in cma / cma)
  for (cohort in age_groups) {
    lq[[cohort]] = ((counts[[cohort]] / counts[['pop_total']]) / (sum(counts[[cohort]]) / sum(counts[['pop_total']])))
  }
  
  lq_long <- melt(lq, id.vars=ignore_cols, measure.vars = age_groups)
  lq_long <- lq_long %>% mutate(variable = as.character(variable))
  write.csv(lq_long, paste("./data/analysis/location_quotient_", suffix, "/location_quotients_", year, ".csv", sep=""))
  
  if(!TURN_OFF_PLOTS){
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
  }
  return(lq_long)
}

run_lq_analysis_year <- function(counts, collector, suffix, ignore_cols=IGNORE_COLS) {
  in_year_lq <- calculate_lqs(counts, suffix)
  in_year_lq$year <- year
  
  collector <- bind_rows (collector, in_year_lq)
  return(collector)
}

if(RUN_LQ){
  cohort_collectors <- create_stat_collectors()
  cohort_lq <- cohort_collectors$lq
  
  broader_age_group_collectors <- create_stat_collectors()
  broader_age_group_lq <- broader_age_group_collectors$lq
  
  for (year in YEARS) {
    counts <- read_counts(year)
    # run cohort analysis
    cohort_counts <- counts
    names(cohort_counts) <- lapply(names(cohort_counts), calculate_cohort)
    cohort_lq = run_lq_analysis_year(counts=cohort_counts,
                                            collector=cohort_lq, 
                                            suffix="cohort")
    
    # run broader_age_group analysis
    if((!((year == 1991) | (year == 1986)))){
      names(counts) <- lapply(names(counts), calculate_age)
      counts <- group_into_life_stages(counts)
      broader_age_group_lq = run_lq_analysis_year(counts=counts, 
                                           collector=broader_age_group_lq, 
                                           suffix="broader_age_group")
    }
  }
  
  cohort_lq$age <- as.numeric(cohort_lq$year) - as.numeric(lapply(cohort_lq$variable, substr, start=9, stop=12))
  broader_age_group_lq <- broader_age_group_lq %>%
    mutate(variable = 
             factor(variable,
                    c("age_20_24",
                      "age_25_34",
                      "age_35_54_and_0_19",
                      "age_55_69", 
                      "age_70_84",
                      "age_85_plus"
                    )
             )
    )
  broader_age_group_lq$age <- broader_age_group_lq$variable
  write.csv(cohort_lq, paste("data/analysis/location_quotient_cohort/lq.csv", sep=""))
  write.csv(broader_age_group_lq, paste("data/analysis/location_quotient_broader_age_group/lq.csv", sep=""))
  
  # create two sets of stat collectors for cohort analysis and broader_age_group analysis
  if(!TURN_OFF_PLOTS) {
    make_longitudinal_lq_plots <- function(lq, suffix) {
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
    
    make_longitudinal_lq_plots(cohort_lq, "cohort")
    make_longitudinal_lq_plots(broader_age_group_lq, "broader_age_group") 
  }
}

# ------------------------------------------------------------------------------
#                       LOCATION QUOTIENT CHANGE CLASSIFICATION
# ------------------------------------------------------------------------------
# ------------------------------- CLASS DEFINITION -----------------------------
# my hero: https://timogrossenbacher.ch/bivariate-maps-with-ggplot2-and-sf/
#                                 CLASSIFICATION
if(RUN_LQ_CHANGE) {
  low_lq_class = paste("0 < LQ < ", LQ_BREAKS$low, " (Low)", sep="")
  even_lq_class = paste(LQ_BREAKS$low, " < LQ < ", LQ_BREAKS$high, " (Even)", sep="")
  high_lq_class = paste(LQ_BREAKS$high, " < LQ (High)", sep="")
  
  classify_lq <- function(x) {
    class = ""
    if(x < LQ_BREAKS$low) {
      class = low_lq_class
    } else if (x > LQ_BREAKS$high) {
      class = high_lq_class
    } else {
      class = even_lq_class
    }
    return(class)
  }
  hh = paste(high_lq_class, "-", high_lq_class)
  eh = paste(even_lq_class, "-", high_lq_class)
  lh = paste(low_lq_class, "-", high_lq_class) 
  he = paste(high_lq_class, "-", even_lq_class)
  ee = paste(even_lq_class, "-", even_lq_class)
  le = paste(low_lq_class, "-", even_lq_class)
  hl = paste(high_lq_class, "-", low_lq_class)
  el = paste(even_lq_class, "-", low_lq_class)
  ll = paste(low_lq_class, "-", low_lq_class)
  
  bivariate_color_scale_lookup <- tibble(
    hh = "#3F2949", # high first lq, high second lq
    eh = "#435786",
    lh = "#4885C1", # low first lq, high second lq
    he = "#77324C",
    ee = "#806A8A", # medium first lq, medium second lq
    le = "#89A1C8",
    hl = "#AE3A4E", # high first lq, low second lq
    el = "#BC7C8F",
    ll = "#CABED0" # low first lq, low second lq
  ) %>%
    gather("lq_class", "lq_class_fill")
  
  # this broke at some point and I had to redo it, check???
  class_labels = c(hh, eh, lh, he, ee, le, hl, el, ll)
  bivariate_color_scale_lookup$lq_class = class_labels
}


# ---------------------------------- APPLY CLASSES------------------------------
if(RUN_LQ_CHANGE) {
  lq_this <- cohort_lq
  lq_this$lq_class <- sapply(lq_this$value, classify_lq)
  
  # make a copy of lq to merge later
  lq_next <- lq_this
  
  # create newly named year columns in this year's LQ for clarity
  lq_this$this_year <- lq_this$year
  lq_this$next_year <- lq_this$year + 5
  
  # match census tracts between YEARS
  lq_merged <- left_join(lq_this, lq_next,
                         by=join_by(ctuid_2021 == ctuid_2021, 
                                    variable==variable,
                                    next_year == year),
                         suffix=c('.this', '.next')
  )
  
  lq_merged$lq_class <- paste(lq_merged$lq_class.this, "-", lq_merged$lq_class.next)
  lq_merged <- left_join(lq_merged, bivariate_color_scale_lookup,
                         by="lq_class")
  lq_merged$age.cieling = sprintf("%02d", (lq_merged$age.this + 4))
  lq_merged$age.floor = sprintf("%02d", lq_merged$age.this)
  lq_merged$age.cieling.next = sprintf("%02d", (lq_merged$age.this + 9))
  lq_merged$age.floor.next = sprintf("%02d", (lq_merged$age.this + 5))
  
  lq_merged$age_label = paste("Age ", lq_merged$age.floor, "-", lq_merged$age.cieling, 
                              " to ", lq_merged$age.floor.next, "-", lq_merged$age.cieling.next, sep="")
  
  lq_merged <- lq_merged %>%
    mutate(age_label = 
             factor(age_label,
                    c(
                      'Age 00-04 to 05-09' ,  
                      'Age 05-09 to 10-14',
                      'Age 10-14 to 15-19'  ,
                      'Age 15-19 to 20-24',
                      'Age 20-24 to 25-29',
                      'Age 25-29 to 30-34'  , 
                      'Age 30-34 to 35-39'  ,
                      'Age 35-39 to 40-44' ,  
                      'Age 40-44 to 45-49'  , 
                      'Age 45-49 to 50-54',   
                      'Age 50-54 to 55-59'  ,
                      'Age 55-59 to 60-64'  , 
                      'Age 60-64 to 65-69'  , 
                      'Age 65-69 to 70-74' ,  
                      'Age 70-74 to 75-79',  
                      'Age 75-79 to 80-84' ,  
                      'Age 80-84 to 85-89'  , 
                      'Age 85-89 to 90-94'  ,
                      'Age 90-94 to 95-99'  , 
                      'Age 95-99 to 100-104'
                    )
             )
    )
  
  write.csv(lq_merged, "data/analysis/year_to_year_classification.csv")
  # 
  # merge with spatial data
  lq_merged <- CENSUS_TRACTS %>%
    right_join(lq_merged,
               by=c('CTUID' = 'ctuid_2021'))
  
  bivariate_color_scale <- bivariate_color_scale_lookup %>%
    separate(lq_class, into=c('BaseYear', "NextYear"), sep=" - ")
  
  bivariate_legend <- ggplot() +
    geom_tile(data=bivariate_color_scale,
              mapping= aes(
                x=BaseYear,
                y=NextYear,
                fill=lq_class_fill)) +
    # labs(x=c("Low", "Even", "High"),
    #      y=c("Low", "Even", "High")) +
    theme(axis.title = element_text(size = 6),
          axis.text.x = element_text(angle=90))+
    scale_fill_identity() +
    coord_fixed()
}

# ---------------------------- PLOT BIVARIATE LQ MAPS --------------------------
plot_cohort_lq_year_to_next <- function(lq_merged, cohort, base_year) {
  next_year = base_year + 5
  base_age = base_year - as.numeric(substr(cohort, 9, 12))
  next_age = base_age + 5
  
  lq <- lq_merged %>%
    filter(this_year == base_year & variable == cohort)
  
  map_title = paste(
    "Location Quotient Change for Cohort ", str_replace(cohort, "_", "-"),
    " from Age ",  base_age, "-", base_age + 4,
    " to ", next_age, "-", next_age + 4,
    sep=""
  )
  map_subtitle = paste(base_year, " Census to ", next_year, " Census", sep="")
  
  lq_bivariate <- ggplot(lq) +
    geom_sf(aes(fill=lq_class_fill)) +
    scale_fill_identity() +
    labs(title=map_title,
         subtitle= map_subtitle) +
    theme_void()
  
  plot <- ggdraw() +
    draw_plot(lq_bivariate, 0.05,0.05,0.95,0.95) +
    draw_plot(bivariate_legend, 0, 0, 0.4, 0.4)
  
  fname <- paste("data/analysis/classification_bivariate_maps/lq_change_",
                 substr(cohort, 4, 12), "_from_", base_year, "_to_", next_year, ".png", sep="")
  save_plot(plot, fname)
}

if(PLOT_LQ_CHANGE_ALL_YEARS & RUN_LQ_CHANGE){
  # run for every cohort every year
  cohorts = unique(lq_merged$variable)
  
  for (base_year in YEARS) {
    for (cohort in cohorts) {
      plot_cohort_lq_year_to_next(lq_merged, cohort, base_year)
    }
  }
}

# ----------------------------- COHORT CASE STUDIES ----------------------------
if(RUN_LQ_CHANGE_CASE_STUDIES & !TURN_OFF_PLOTS){
  base_year = 1991
  cohort = "b. 1967_1971"
  
  example_lq <- lq_merged %>%
    filter((variable == cohort) & (this_year == base_year))
  
  ## LQ plots
  example_lq_plot <- ggplot(example_lq) +
    geom_sf(aes(fill = value.this)) +
    scale_fill_viridis_c(limits=c(0,2.75)) +
    labs(fill="Location Quotient",
         title="1991, age 20-24") +
    theme_void()
  
  save_plot(example_lq_plot, "data/analysis/lq_example/lq_1967_in_1991.png")
  
  example_lq_plot <- ggplot(example_lq) +
    geom_sf(aes(fill = value.next)) +
    scale_fill_viridis_c(limits=c(0,2.75)) +
    labs(fill="Location Quotient",
         title="1996, age 25-29") +
    theme_void()
  save_plot(example_lq_plot, "data/analysis/lq_example/lq_1967_in_1996.png")
  
  ## LQ Classification Plots
  example_lq_plot <- ggplot(example_lq) +
    geom_sf(aes(fill = as.factor(lq_class.this))) +
    # scale_fill_viridis_b(option="magma") +
    labs(fill="Location Quotient Class",
         title="1991, age 20-24") +
    theme_void()
  
  save_plot(example_lq_plot, "data/analysis/lq_example/lq_class_1967_in_1991.png")
  
  example_lq_plot <- ggplot(example_lq) +
    geom_sf(aes(fill = as.factor(lq_class.next))) +
    # scale_fill_viridis_b(option="magma") +
    labs(fill="Location Quotient Class",
         title="1996, age 25-29") +
    theme_void()
  save_plot(example_lq_plot, "data/analysis/lq_example/lq_class_1967_in_1996.png")
  
  # values=rescale(c(0,1,2), to=c(0,1))
  
  # LQ Cohort Interpretation
}

# ---------------------------------- COHORT STUDY ------------------------------
if(RUN_COHORT_STUDY & !TURN_OFF_PLOTS) {

 
  make_focused_lq_maps <- function(focused_cohorts, group_name) {
    focused_lq <- lq_merged %>%
      filter((variable %in% focused_cohorts))
    
    # MAP OF LQ CHANGES
    focused_map <- ggplot(focused_lq) +
      geom_sf(aes(fill=lq_class_fill)) +
      facet_grid(age_label~variable) +
      labs(x="Birth-Year Cohort", y="LQ Change Between Ages") +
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
                            nrow=2, ncol=4, page=i)
      save_plot(one_page, paste("data/analysis/cohorts_study/", group_name, "_map_", i, ".png", sep=""))
    }
  }

  make_focused_lq_maps(group1, 'group1')
  make_focused_lq_maps(group2, 'group2')
  make_focused_lq_maps(group3, 'group3')
  make_focused_lq_maps(group4, 'group4')
  
}

if(RUN_LQ_FREQ_PLOTS & !TURN_OFF_PLOTS) {
  for(cohort in unique(lq_merged$variable)){
    focused_lq <- lq_merged %>%
      filter(variable == cohort)
    
    focused_lq <- na.omit(focused_lq)
    
    p <- ggplot(focused_lq) +
      geom_bar(aes(fill=lq_class_fill, x=age_label)) +
      facet_grid(fct_rev(lq_class.next) ~ lq_class.this,
                 axis.labels="all") +
      scale_fill_identity() +
      scale_x_discrete() +
      ylim(0, 500) +
      labs(x=paste("Age Group (Cohort ", cohort, ")", sep=""), 
           y="Count of Census Tracts",
           title="Frequency of Location Quotient Change Class"
      ) +
      theme_minimal() +
      theme(axis.text.x = element_text(angle=90))
    
    p <- grid.arrange(p,top='Base Year LQ', right='Next Year LQ')
    
    save_plot(p, paste("data/analysis/freq_lq_change/freq_lq_change_", cohort, ".png", sep=""))
    
  }
  
}

# ------------------------------------------------------------------------------
#                         CHARACTERISTICS VS LQ CHANGE
# ------------------------------------------------------------------------------
# do next!
if(RUN_CHARACTERISTIC_CORRELATIONS){
  characteristics = read_characteristics()
  characteristics$next_year = characteristics$census_year
  characteristics$CTUID = characteristics$ctuid_2021
  
  characteristics_percentiles <- characteristics 
  characteristics_percentiles = characteristics_percentiles %>%
    mutate(rental = seq.int(n())[order(rental)] / n(), .by = census_year)%>%
    mutate(commute_non_auto = seq.int(n())[order(commute_non_auto)] / n(), .by = census_year)%>%
    mutate(single_detached = seq.int(n())[order(single_detached)] / n(), .by = census_year)%>%
    mutate(pop_density_per_km_0_1 = seq.int(n())[order(pop_density_per_km_0_1)] / n(), .by = census_year)


  
  # https://stackoverflow.com/questions/72255044/calculating-n-quantiles-by-group-in-tidyverse

  lq_characteristics_merged = left_join(lq_merged,
                                        characteristics_percentiles,
                                        by=c('CTUID', 'next_year'))
  lq_characteristics_merged <- lq_characteristics_merged %>%
    filter(!(next_year == 2026))
  lq_characteristics_merged <- rename(lq_characteristics_merged, cohort = variable)
  
  for (age in unique(lq_characteristics_merged$age_label)) {
    lq_characteristics <- lq_characteristics_merged %>%
      filter((age_label==age))
    # https://stackoverflow.com/questions/36531906/change-decrease-point-size-in-ggally-and-ggpairs
    lq_melted = melt(lq_characteristics, id.vars=c("CTUID", "lq_class_fill", "cohort"),
                       measure.vars=USE_CHARACTERISTICS)
      
    p <- ggplot(lq_melted, aes(value)) +
      geom_density(aes(color=lq_class_fill), 
                   alpha = 0.2) +
      facet_grid(cohort~variable) +
      labs(title=age) +
      ylim(0, 4) +
      scale_color_identity()+
      theme_minimal()
    
    save_plot(p, 
              paste("data/analysis/characteristics_corr/characteristics_density_", 
                    age, ".png", sep="")
              )
  }
  
  focused_lq_characteristics <- lq_characteristics_merged %>%
    filter((cohort=='b. 1972_1976'))

  lq_melted = melt(focused_lq_characteristics, id.vars=c("CTUID", "lq_class_fill", "age_label"),
                   measure.vars=USE_CHARACTERISTICS)
  
  p <- ggplot(lq_melted, aes(value)) +
    geom_density(aes(color=lq_class_fill), 
                 alpha = 0.2) +
    facet_grid(age_label~variable) +
    labs(title="Census Tract Characteristic Frequency for Cohort b. 1972_1976 LQ Change Classses") +
    ylim(0, 5) +
    theme(strip.text.y.right = element_text(angle=90)) +
    scale_color_identity()+
    theme_minimal()
  
  save_plot(p, 
            paste("data/analysis/characteristics_corr/characteristics_density_1972_1976", ".png", sep="")
  )
  
  for (cohort in unique(lq_characteristics_merged$variable)) {
      for(base_year in YEARS) {
        floor_age = base_year - as.numeric(substr(cohort,9,12))
        ceiling_age = floor_age + 4
        title=paste("Cohort ", cohort, " (Age " , floor_age, "-", ceiling_age, 
                    " to ", floor_age + 5, "-", ceiling_age + 5, ")", sep="")
        
        lq_characteristics_year <- lq_characteristics_merged %>%
          filter((variable==cohort) & (this_year == base_year))
        # https://stackoverflow.com/questions/36531906/change-decrease-point-size-in-ggally-and-ggpairs
        
        if(((length(lq_characteristics_year)) > 0) & !(year == 2021)) {
          p <- ggpairs(data=lq_characteristics_year,
                       mapping=aes(colour=lq_class_fill),
                       columns=USE_CHARACTERISTICS,
                       upper = list(continuous = wrap("points", size=0.1)),
                       lower = list(continuous = wrap("points", size=0.1)),
                       diag = list(continuous = "blankDiag")
          ) +
            scale_colour_identity()+
            labs(title=title) +
            theme_minimal()
          
          ggsave(paste("data/analysis/characteristics_corr/characteristics_corr_", 
                       cohort, "_in_", base_year, ".png", sep=""), 
                 p,
                 width=9,
                 height=6)
          # id.vars=ignore_cols, measure.vars = age_groups
          
        }
      }
  }
  
  characteristics = read_characteristics()
  
  for (year in YEARS) {
    year_characteristics = characteristics %>% filter(census_year==year)
    p <- ggpairs(data=year_characteristics,
                 columns=USE_CHARACTERISTICS) +
      theme_minimal()
    
    ggsave(paste("data/analysis/characteristics_corr/characteristics_corr_", year, ".png", sep=""), 
           p,
           width=9,
           height=6)  
  }
}
# ------------------------------------------------------------------------------
#                         DESCRIPTIVE GRAPHS
# ------------------------------------------------------------------------------
if(RUN_DESCRIPTIVE_GRAPHS) {
  map_boundaries <- function(sf, geo_name, geo_col) {
    geo_map <- ggplot(sf) +
      geom_sf(aes_string(fill=geo_col), linewidth = 1, alpha=0) +
      geom_label_repel(
        data = sf,
        aes_string(label = geo_col, geometry = 'geom'),
        stat = "sf_coordinates", seed = 4321,
        size = 2
      ) +
      theme_minimal() +
      theme(axis.text.x = element_blank())
    geo_map_fname = paste('./data/output/', geo_name, '_boundary_map_2021.png',sep="")  
    save_plot(geo_map, geo_map_fname)
  }
  
  
  # Census Divisions Map
  
  census_divisions = read_sf("data/boundaries/cd.gpkg")
  
  geo_map <- ggplot(census_divisions) +
    geom_sf(aes(fill=factor(CDNAME)), color="white", linewidth=1) +
    labs(fill="Census Division") +
    theme_void()
  geo_map_fname = paste('./data/output/census_division_boundary_map_2021.png',sep="")  
  save_plot(geo_map, geo_map_fname)
  
  # Population Density Map
  counts_list = list()
  n_years = length(YEARS)
  for(i in 1:n_years) {
    year = YEARS[[i]]
    counts = read_counts(year)[c('ctuid_2021', 'pop_total')]
    counts$year = year
    counts_list[[i]] <- counts
  }

  all_years_df <- rbindlist(counts_list)
  all_years_df <- rename(all_years_df, CTUID = ctuid_2021)
  
  all_years_sf <- full_join(CENSUS_TRACTS, all_years_df)
  all_years_sf$pop_density <- all_years_sf$pop_total / all_years_sf$LANDAREA
  all_years_sf$pop_density <- all_years_sf$pop_density %>%
    replace(is.na(.), 0)
  all_years_sf <- all_years_sf %>%
    drop_na()

  census_divisions = read_sf("data/boundaries/cd.gpkg")
  pop_density_map <- ggplot(all_years_sf) +
    geom_sf(aes(fill=pop_density),
            color=NA) +
    facet_wrap(~year) +
    theme_void() +
    scale_fill_viridis(name = "pop_density", 
                       transform = 'log10',
                       labels=label_comma(),
                       option="magma") +
    labs(fill="Population per Square Kilometre") +
    geom_sf(data=census_divisions,
            linewidth=0.5,
            fill=NA,
            color="black") +
    geom_sf_text(data=census_divisions,
                 aes(label=CDNAME),
                 size=2,
                 color='cyan')

  save_plot(pop_density_map, 
            paste('data/analysis/pop_density_map.png', sep=""))
  
  cd_lookup = read.csv('data/output/statistics/census_division/census_tract_census_division_lookup_table.csv',
                                colClasses=c("ctuid_2021" = "character"))
  cd_lookup <- rename(cd_lookup, CTUID = ctuid_2021)
  cd_lookup <- rename(cd_lookup, `Census Division` = geo_title )
  all_years_sf_ct_cd <- left_join(all_years_sf, cd_lookup)
  all_years_sf_ct_cd$pop_density_log10 <- log10(all_years_sf_ct_cd$pop_density)
  pop_density_hist <- ggplot(all_years_sf_ct_cd) +
    geom_histogram(aes(x=pop_density_log10)) +
    facet_grid(`Census Division` ~ year, 
               scales = "free_y",
               margins=c('Census Division')) +
    theme_minimal() +
    theme(axis.text.x = element_text(size=5)) +
    labs(x="log10(Population per Square Kilometre)",
         y="Count of Census Tracts")
  save_plot(pop_density_hist, 
            paste('data/analysis/pop_density_histogram.png', sep=""))
  
  census_divisions <- census_divisions %>%
    st_cast('MULTIPOLYGON')
  write_sf(census_divisions, 'data/boundaries/cd_fixed.gpkg')

}

