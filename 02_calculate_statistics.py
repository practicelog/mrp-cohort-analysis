import pandas as pd

# Step 1: Read adjusted cohort counts by census tract
adjusted_ct_data = {
    1981 : pd.DataFrame(), 
    1986 : pd.DataFrame(), 
    1991 : pd.DataFrame(), 
    1996 : pd.DataFrame(), 
    2001 : pd.DataFrame(), 
    2011 : pd.DataFrame(), 
    2016 : pd.DataFrame(), 
    2021 : pd.DataFrame()
}

for year in adjusted_ct_data:
    fname = './data/output/age-by-ct/' + str(year) + '.csv'
    adjusted_ct_data[year] = pd.read_csv(fname, index_col='ctuid_2021')

# Step 2: 