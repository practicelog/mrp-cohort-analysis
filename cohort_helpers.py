import pandas as pd

def apply_to_cols(year, function):
    floor_ages = range(0,100,5)
    cieling_ages = [x + 4 for x in floor_ages]
    cieling_birth_years = [year - x for x in floor_ages]
    floor_birth_years = [x - 4 for x in cieling_birth_years]
