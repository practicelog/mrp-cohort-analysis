import matplotlib.pyplot as plt

def get_age_and_cohort_dictionaries(year):
    floor_ages = range(0,100,5)
    cieling_ages = [x + 4 for x in floor_ages]
    cieling_years = [year - x for x in floor_ages]
    floor_years = [year - x for x in cieling_ages]
    ages_cohort = {}
    cohort_ages = {}
    for i in range(len(floor_ages)):
        age_range = str(floor_ages[i]) + "_" + str(cieling_ages[i])
        cohort = str(floor_years[i]) + "_" + str(cieling_years[i])
        ages_cohort[age_range] = cohort
        cohort_ages[cohort] = age_range
    return ages_cohort, cohort_ages

def get_all_cohorts():
    floor_years = range(1912, 2018, 5)
    cieling_years = [x + 4 for x in floor_years]
    cohort_list = []
    for i in range(len(floor_years)):
        cohort = str(floor_years[i]) + "_" + str(cieling_years[i])
        cohort_list.append(cohort)
    return cohort_list

def plot_category(df, folder, title):
    fname = 'data/output/' + folder + "-graphs-line/" + folder + "-line-" + str(title) + ".png"
    df.plot(kind='line', alpha = 0.5, legend=False)
    plt.savefig(fname)
    plt.close()

    fname = 'data/output/' + folder + "-graphs-area/" + folder + "-area-" + str(title) + ".png"
    df.plot(kind='area', legend=False)
    plt.savefig(fname)
    plt.close()

def plot_cohorts(dfs, folder):
    for category in dfs.keys():
        plot_category(dfs[category], folder, category)
