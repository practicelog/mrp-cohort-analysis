

graph_stat_by_age_facet_geo <- function(data, title) {
  data <- add_age_column(data)
  plot <- data %>% 
    ggplot(aes(x = age_floor, y = statistic, color = cohort, group = cohort)) +
    geom_line() +
    ggtitle(title) +
    facet_wrap(~geo_title, scale="fixed") +
    labs(x="Age (Youngest in Cohort)") +
    scale_x_continuous(breaks=c(0,20,40,60,80,100))
  
  return(plot + theme_minimal())
}

graph_stat_by_age_facet_cohort <- function(data, title) {
  data <- add_age_column(data)
  plot <- data %>% 
    ggplot(aes(x = age_floor, y = statistic, color = geo_title, group = geo_title)) +
    geom_line() +
    ggtitle(title) +
    facet_wrap(~cohort, scale="fixed") +
    labs(x="Age (Youngest in Cohort)") +
    scale_x_continuous(breaks=c(0,20,40,60,80,100))
  
  return(plot + theme_minimal())  
}

graph_stat_by_age_facet_grid <- function(data, title) {
  data <- add_age_column(data)
  plot <- data %>% 
    ggplot(aes(x = age_floor, y = statistic)) +
    geom_line() +
    ggtitle(title) +
    facet_grid(cohort ~ geo_title, scale="fixed") +
    labs(x="Age (Youngest in Cohort)")
  
  plot + theme_minimal()
}

# MAPPING FUNCTIONS
map_ct_characteristics <- function(stats, census_tracts, stat_type) {
  merged <- census_tracts %>%
    right_join(stats,
               by=c('CTUID' = 'ctuid_2021'))
  
  for (col in colnames(stats[,!names(stats) %in% c('ctuid_2021', 'census_year', "X")])) {
    print(paste("Mapping", stat_type, "of", col))
    p <- ggplot(merged) + 
      geom_sf(aes_string(fill=col),linetype=0) +
      facet_wrap(~census_year) +
      theme_minimal() +
      theme(axis.text.x = element_blank())
    fname = paste('./data/output/ct_characteristics/', col, "_", stat_type, "_map.png", sep="")
    save_plot(p, fname)
  }
}

map_boundaries <- function(sf, geo_name, geo_col) {
  geo_map <- ggplot(sf) +
    geom_sf(aes_string(color=geo_col), linewidth = 1, alpha=0) +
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
