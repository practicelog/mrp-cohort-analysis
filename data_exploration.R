
# Positionality Statement

kw <- read_sf("./data/positionality_statement/kw.kml")
gta <- read_sf("./data/positionality_statement/gta.kml")
toronto_bbox <- c(left = -81.210938, bottom = 43.085005, right = -77.736511, top = 44.337667)


# Q1a: What are the cohort sizes in the study area, and how have they changed over time?

ct_counts = read.csv('./data/output/statistics/census_tract/census_tract_count.csv',
                     colClasses=c("geo_name" = "character",
                                  "geo_title" = "character"))

ct_counts$statistic <- replace_na(ct_counts$statistic, 0)

cohort_counts <- ct_counts %>%
  group_by(census_year, cohort) %>%
  summarise(statistic = sum(statistic))

cohort_counts <- add_age_column(cohort_counts)

pop_pyramid <- ggplot(cohort_counts, 
                      aes(x=age_floor, y= statistic, fill=as.factor(cohort_counts$census_year))) + 
  geom_bar(stat="identity") +
  facet_wrap(~cohort) +
  scale_y_continuous(labels = scales::comma) +
  scale_x_continuous(breaks=c(0,20,40,60,80,100)) +
  labs(x= "Age", 
       y= "Count of Cohort", 
       fill="Census Year", 
       # title="Age Composition of Toronto CMA by Census Year and Cohort"
  ) +
  theme_minimal()

pop_pyramid

save_plot(pop_pyramid, './data/analysis/Q1a_Cohort_Sizes_of_the_Toronto_CMA.png')

pop_pyramid2 <- ggplot(cohort_counts, 
                       aes(x=age_floor, y= statistic, colour=as.factor(cohort_counts$census_year))) + 
  # geom_bar(stat="identity") +
  geom_line() +
  geom_point() +
  scale_y_continuous(labels = scales::comma) +
  scale_x_continuous(breaks=c(0,20,40,60,80,100)) +
  labs(x= "Age", 
       y= "Count of Age Group", 
       colour="Census Year", 
       # title="Age Composition of Toronto CMA by Census Year"
  ) +
  theme_minimal()

pop_pyramid2

save_plot(pop_pyramid2, './data/analysis/Q1a_Age_Composition_of_Toronto_CMA_by_Census_Year.png')

current_counts <- cohort_counts %>% 
  filter(census_year == 2021) %>%
  arrange(age_floor)
write.csv(current_counts, './data/analysis/Q1a_cohort_counts_2021.csv', row.names= FALSE)

# Q1b: What factors, like immigration and deaths, affect the cohorts, and how?
{r}
census_divisions = c('Durham', 'York', 'Toronto', 'Peel', 'Dufferin', 'Halton', 'Simcoe')

components <- read.csv('./data/components-of-demographic-change/1710015301_databaseLoadingData.csv')

components$GEO <- str_replace(components$GEO, ", Ontario", "")

filtered_components <- components %>% 
  filter(GEO %in% census_divisions) %>%
  filter(Age.group != "All ages")

filtered_components$year <- as.numeric(substr(filtered_components$REF_DATE, 1, 4))
filtered_components$age_floor <- as.numeric(substr(filtered_components$Age.group, 1,2))
filtered_components$birth_year <- filtered_components$year - filtered_components$age_floor

cohort_floor_years = c(5*(382:404) + 2)
filtered_components$cohort <- cut(filtered_components$birth_year,
                                  breaks=cohort_floor_years)

demo_change_plot <- ggplot(filtered_components, aes(x=year, y=VALUE, fill=as.factor(cohort))) +
  geom_area() +
  facet_grid(Components.of.population.growth ~ GEO, labeller = label_wrap_gen()) +
  scale_x_continuous(breaks=c(2001, 2011, 2021)) +
  scale_y_continuous(labels = scales::comma) +
  labs(x='Year', y='Count', fill='Birth Year') +
  theme_minimal() +
  theme(strip.text.y = element_text(size=6),
        axis.text=element_text(size=6))

save_plot(demo_change_plot, './data/analysis/Q1b_demographic_change.png')

# Q2a. What stories do different measures of youthification tell of young adults' spatial distribution over time in the Toronto CMA?

stats = c('count', 'cohort_proportion', 'local_proportion', 'location_quotient')
ages = c(25, 30)
age = 25
for (stat in stats) {
  data_fname = paste('./data/output/statistics/census_tract/census_tract_', stat, ".csv", sep="")
  data <- read.csv(data_fname,
                   colClasses=c("geo_name" = "character",
                                "geo_title" = "character"))
  
}

data <- add_age_column(data)
data <- data %>% filter(age_floor == age)

census_tracts = read_sf('./data/boundaries/ct.gpkg')

merged <- census_tracts %>%
  right_join(data,
             by=c('CTUID' = 'geo_name'))

p <- ggplot(merged) + 
  geom_sf(aes(fill=statistic),linetype=0) +
  facet_wrap(~census_year) +
  theme_minimal() +
  scale_fill_viridis() +
  theme(axis.text.x = element_blank()) +
  labs(fill=stat)
map_fname = paste('./data/analysis/', 'map_', age, '_', stat, ".png", sep="")
save_plot(p, map_fname)
p






# Simpson's RDI vs CT Characteristics

# left_join(d1, d2, by = c("x" = "x2", "y" = "y2"))


year = 1991
all_years_characteristics <- data.frame(matrix(nrow = 0, ncol = 12)) 
names(all_years_characteristics) = c(
  "ctuid_2021",
  "commute_non_auto",
  "commute_walk",
  "recent_migrants_outside_canada",
  "non_movers",
  "single_detached",
  "non_family_hhlds",
  "rental",
  "dwell_bedrooms_0_to_1",
  "pop_density_per_km",
  "dwell_density_per_km",
  "year"
)
for (year in years) {
  ct_characteristics <- read.csv(paste('data/output/ct_characteristics/ct_characteristic_rates_census_tract_', year, ".csv", sep=''),
                                 colClasses=c("ctuid_2021" = "character")) %>%
    replace(is.na(.), 0)
  
  simpsons_rdi <- read.csv(paste('data/analysis/simpsons_rdi_paired/simpsons_rdi_paired_', year, '.csv', sep=""),
                           colClasses=c("ctuid_2021" = "character")) %>%
    replace(is.na(.), 0)
  
  simpsons_rdi <- left_join(simpsons_rdi, ct_characteristics,
                            by=c("ctuid_2021" = "ctuid_2021"))
  
  simpsons_rdi <- simpsons_rdi[,!names(simpsons_rdi) %in% c('ctuid_2021',
                                                            "pop_total",
                                                            "n_sum",
                                                            "N_term",
                                                            "X"
  )]
  simpsons_rdi <- simpsons_rdi %>% 
    replace(is.na(.), 0)
  simpson_cor <- cor(simpsons_rdi, use='pairwise.complete.obs')
  fname = paste("./data/analysis/simpsons_rdi_paired/simpson_rdi_paired_correlation_matrix_", year, ".png", sep="")
  
  png(fname, width = 2700, height = 1800, units = "px", res=300)
  
  corrplot.mixed(simpson_cor, 
                 lower='number',
                 lower.col='black', 
                 number.cex=0.8,
                 upper='circle',
                 order='alphabet',
                 tl.pos='lt',
                 tl.cex=0.8)
  
  dev.off()
}


# correlation coefficients for ct characteristics

for(year in years) {
  rates_fname <- paste('./data/output/ct_characteristics/ct_characteristic_rates_ct_', year, '.csv', sep="")
  data <- read.csv(rates_fname)
  data <- data[,!names(data) %in% c('ctuid_2021')]
  data <- scale(data)
  # https://cran.r-project.org/web/packages/corrplot/vignettes/corrplot-intro.html
  correlation_matrix = cor(data, use='pairwise.complete.obs')
  fname = paste("./data/output/ct_characteristics/correlation_matrices/correlation_matrix_plot_", year, ".png", sep="")
  
  png(fname, width = 2700, height = 1800, units = "px", res=300)
  corrplot.mixed(correlation_matrix, 
                 lower='number',
                 lower.col='black', 
                 number.cex=0.8,
                 upper='circle',
                 order='AOE',
                 tl.pos='lt',
                 tl.cex=0.8)
  dev.off()
}


# maps of variables?


quantiles_fname = "./data/output/all_relative_quantiles_census_tract_characteristics.csv"
rates_fname = "./data/output/all_rates_census_tract_characteristics.csv"
quantiles = read.csv(quantiles_fname)
rates = read.csv(rates_fname)

census_tracts_fname = "./data/boundaries/ct.gpkg"
census_tracts <- read_sf(census_tracts_fname)

map_ct_characteristics(quantiles, census_tracts, 'quantiles')
map_ct_characteristics(rates, census_tracts, 'rates')


## maps of geographies

census_tracts_fname = "./data/boundaries/ct.gpkg"
census_tracts <- read_sf(census_tracts_fname)

census_divisions_fname = "./data/boundaries/cd.gpkg"
census_divisions <- read_sf(census_divisions_fname)

map_boundaries(census_divisions, 'census_division', 'CDNAME')



# statistic graphs
{r fig.width=9, fig.height=6}
characteristics = c(
  'commute_non_auto',
  'commute_walk',
  'recent_migrants_outside_canada',
  'non_movers',
  'single_detached',
  'non_family_hhlds',
  'rental',
  'dwell_bedrooms_0_to_1',
  'pop_density_per_km',
  'dwell_density_per_km',
  'census_division',
  'census_subdivision',
  'census_tract')

statistics = c("count", 'local_proportion', 'cohort_proportion', 'location_quotient')
for(characteristic in characteristics) {
  print(paste('Graphing', characteristic))
  # reference_table_fname = paste("./data/output/" , characteristic , "/" , characteristic , "_reference_quantile_bins_2021.csv", sep="")
  # reference_table = read.csv(reference_table_fname)
  for(stat in statistics){
    data_fname = paste("./data/output/statistics/" , characteristic , "/" , characteristic , "_" , stat , ".csv", sep="")
    title = paste(stat , " of " , characteristic , " quantile (relative to 2021) by age and cohort", sep="")
    data = read.csv(data_fname)
    
    graph_fname = paste('./data/output/statistics/', characteristic, '/', characteristic, "_", stat, "_facet_geo.png", sep="")
    p1 <- graph_stat_by_age_facet_geo(data, title)
    save_plot(p1, graph_fname)
    
    graph_fname = paste('./data/output/statistics/', characteristic, '/', characteristic, "_", stat, "_facet_cohort.png", sep="")
    p2 <- graph_stat_by_age_facet_cohort(data, title)
    save_plot(p2, graph_fname)
  }
}



# Map Toronto CMA Boundaries by Year

# toronto_bbox <- c(left = -81.210938, bottom = 43.085005, right = -77.736511, top = 44.337667)
# -81.210938,43.085005,-77.736511,44.337667
# https://bboxfinder.com/#0.000000,0.000000,0.000000,0.000000

# READ DATA
cma_all_years = read_sf("./data/boundaries/cma-boundaries/AllTorontoCMABoundaryYears.gpkg")
cma_all_years <- transform(cma_all_years, year = as.character(year))
# roads <- read_sf("./data/ontario-road-network-element/TorontoCMARoads.gpkg")
census_subdivisions <- read_sf("./data/boundaries/csd.gpkg")

# MAKE MAP
# https://r-graph-gallery.com/327-chloropleth-map-from-geojson-with-ggplot2.html
cma_map <- ggplot(cma_all_years) +
  geom_sf(data = census_subdivisions, linewidth = 0.5, alpha = 0) +
  geom_sf(aes(color=year), linewidth = 1, alpha=0) +
  geom_label_repel(
    data = census_subdivisions,
    aes(label = CSDNAME, geometry = geom),
    stat = "sf_coordinates", seed = 4321,
    size = 2
  ) +
  theme_void() + 
  scale_colour_discrete(aesthetics = "colour") +
  labs(color= "Census Year")

cma_map_fname = './data/output/cma_boundary_map_years.png'  
save_plot(cma_map, cma_map_fname)



# Histogram of characteristics


ct_local_proportion = read.csv('./data/output/census_tract/census_tract_local_proportion.csv',
                               colClasses=c("geo_name" = "character",
                                            "geo_title" = "character"))

ct_local_proportion <- add_age_column(ct_local_proportion)
ct_local_proportion$census_year <- as.factor(ct_local_proportion$census_year)

hist_plot <- ggplot(ct_local_proportion,
                    aes(statistic, colour=cohort)) +
  geom_freqpoly(binwidth=0.025) +
  facet_wrap(~age_floor) +
  theme_minimal()

ct_local_prop_histogram_fname = './data/output/census_tract/census_tract_local_proportion_histogram.png'  
save_plot(hist_plot, ct_local_prop_histogram_fname)

