*******************************************************
* Project 1: Exploratory Data Analysis – ANSUR II
* Course: Data Management, Analytics, and Visualization 26
* Name: Monica Sarker
* Date: February 26, 2026
*******************************************************

* Clear environment
clear all
set more off

* Set working directory 
cd "C:\Users\17162\Box\Data Analytics_Hlt Resourses\Project 1"
*-----------------------------------------------------
* Step 1: Initial Data Inspection
*-----------------------------------------------------

* Load the ANSUR II dataset
use "ansur2allV2.dta", clear

* Inspect dataset structure, variable types, and labels
describe

* Review detailed information on variables, values, and missingness
codebook

*identify neumeric variable
*Negative missing codes only exist in numeric variables
ds, has(type numeric)
local numvars `r(varlist)'

* Review categorical variables
tabulate gender
tabulate dodrace
tabulate component
tabulate branch
tabulate writingpreference
tabulate installation

* Review continuous variables: ranges, distributions, missingness
summarize stature weightkg waistcircumference kneeheightmidpatella ///
          thumbtipreach span footlength chestcircumference ///
          bicristalbreadth hipbreadth hipbreadthsitting ///
          functionalleglength, detail

* Summarize missing values across all variables
misstable summarize

* Note: Measurement units and variable definitions were verified
* using ANSUR II documentation (lengths in mm, weight in kg*10)

*-----------------------------------------------------
* Step 2: Recode documented missing values
*-----------------------------------------------------

foreach var of varlist stature weightkg waistcircumference kneeheightmidpatella ///
    thumbtipreach span footlength chestcircumference ///
    bicristalbreadth hipbreadth hipbreadthsitting ///
    functionalleglength cervicaleheight trochanterionheight {

    replace `var' = .a if `var' == -77
    replace `var' = .b if `var' == -88
    replace `var' = .c if `var' == -99
}


* Check missingness after recoding
misstable summarize

count if stature == .c
count if weightkg == .c

 *-----------------------------------
* Step 3a: Unique key for each observation
*-----------------------------------

capture drop uniq_id
gen long uniq_id = _n
label variable uniq_id "Unique observation ID"


*-----------------------------------------------------
* Step 3b: Enforce Age Eligibility (≥ 18 Years)
*-----------------------------------------------------

* Check age distribution before exclusion
summarize age

* Drop participants younger than 18
drop if age < 18

* Verify age distribution after exclusion
summarize age


*-----------------------------------------------------
* Step 3c: Convert anthropometric measurements from mm to cm
*-----------------------------------------------------

* Stature-related measures
gen double stature_cm                 = stature/10                 if stature < .
gen double cervicaleheight_cm         = cervicaleheight/10         if cervicaleheight < .
gen double trochanterionheight_cm     = trochanterionheight/10     if trochanterionheight < .
gen double waistheightomphalion_cm    = waistheightomphalion/10    if waistheightomphalion < .
gen double kneeheightmidpatella_cm    = kneeheightmidpatella/10    if kneeheightmidpatella < .
gen double functionalleglength_cm     = functionalleglength/10     if functionalleglength < .

* Reach and length measures
gen double span_cm                    = span/10                    if span < .
gen double thumbtipreach_cm           = thumbtipreach/10           if thumbtipreach < .
gen double footlength_cm              = footlength/10              if footlength < .

* Circumference and breadth measures
gen double waistcircumference_cm      = waistcircumference/10      if waistcircumference < .
gen double chestcircumference_cm      = chestcircumference/10      if chestcircumference < .
gen double hipbreadth_cm              = hipbreadth/10              if hipbreadth < .
gen double hipbreadthsitting_cm       = hipbreadthsitting/10       if hipbreadthsitting < .
gen double bicristalbreadth_cm        = bicristalbreadth/10        if bicristalbreadth < .

*-----------------------------------------------------
* Variable labels
*-----------------------------------------------------
label variable stature_cm              "Stature (cm)"
label variable cervicaleheight_cm      "Cervicale height (cm)"
label variable trochanterionheight_cm  "Trochanterion height (cm)"
label variable waistheightomphalion_cm "Waist height at omphalion (cm)"
label variable kneeheightmidpatella_cm "Knee height midpatella (cm)"
label variable functionalleglength_cm  "Functional leg length (cm)"
label variable span_cm                 "Arm span (cm)"
label variable thumbtipreach_cm        "Thumb tip reach (cm)"
label variable footlength_cm           "Foot length (cm)"
label variable waistcircumference_cm   "Waist circumference (cm)"
label variable chestcircumference_cm   "Chest circumference (cm)"
label variable hipbreadth_cm            "Hip breadth (cm)"
label variable hipbreadthsitting_cm     "Hip breadth sitting (cm)"
label variable bicristalbreadth_cm      "Bicristal breadth (cm)"

*---------------------------------------------
* End of unit conversion step
*---------------------------------------------

*-----------------------------------------------------
* Step 4: Identify suspect and unreasonable values
*-----------------------------------------------------

* Create overall suspect flag (0/1)
capture drop suspect_flag
gen byte suspect_flag = 0
label variable suspect_flag "Any suspect/unreasonable anthropometric value (1=yes)"

* Flag implausible values based on biological plausibility

* Height (cm)
replace suspect_flag = 1 if stature_cm < 140 | stature_cm > 210

* Weight (kg) – already in kg (no conversion needed)
replace suspect_flag = 1 if weightkg < 40 | weightkg > 200

* Waist circumference (cm)
replace suspect_flag = 1 if waistcircumference_cm < 60 | waistcircumference_cm > 150

* Chest circumference (cm)
replace suspect_flag = 1 if chestcircumference_cm < 70 | chestcircumference_cm > 160

* Arm span (cm)
replace suspect_flag = 1 if span_cm < 130 | span_cm > 230

* Foot length (cm)
replace suspect_flag = 1 if footlength_cm < 18 | footlength_cm > 35

* Thumb tip reach (cm) – extreme outliers present in data
replace suspect_flag = 1 if thumbtipreach_cm > 120

* Review overall suspect flag
tab suspect_flag

*-----------------------------------------------------
* Duplicates: check by uniq_id, flag, and save
*-----------------------------------------------------

*---------------------------------------------
* Step 5: Possible duplicates (flag + save)
*---------------------------------------------

capture drop dup_tag possible_dup

duplicates tag gender age dodrace component branch writingpreference installation ///
    stature weightkg, gen(dup_tag)

gen byte possible_dup = (dup_tag > 0)
label variable possible_dup "Possible duplicate observation (1=yes)"

tab possible_dup


*  Save duplicates to a separate dataset (may be empty if none)
preserve
keep if possible_dup == 1
save "ansur2_possible_duplicates.dta", replace
restore


*-----------------------------------------------------
* Step 6: Create Required New Variables
*-----------------------------------------------------

*-----------------------------------------------------
* 6a) BMI (continuous) and BMI category (WHO adult cut points)
*-----------------------------------------------------

gen height_m = stature / 1000
label variable height_m "Height (meters)"

gen bmi = weightkg / (height_m^2)
label variable bmi "Body Mass Index (kg/m^2)"

gen bmi_cat = .
replace bmi_cat = 1 if bmi < 18.5
replace bmi_cat = 2 if bmi >= 18.5 & bmi < 25
replace bmi_cat = 3 if bmi >= 25 & bmi < 30
replace bmi_cat = 4 if bmi >= 30
replace bmi_cat = 9 if missing(bmi)

label define bmilbl 1 "Underweight" 2 "Normal weight" 3 "Overweight" 4 "Obese" 9 "Missing BMI", replace
label values bmi_cat bmilbl
label variable bmi_cat "BMI category (WHO)"

tab bmi_cat, missing


*-----------------------------------------------------
* 6c) Season of measurement
*-----------------------------------------------------

gen meas_month = month(date)
label variable meas_month "Month of measurement"

gen season = .
replace season = 1 if inlist(meas_month,12,1,2)
replace season = 2 if inlist(meas_month,3,4,5)
replace season = 3 if inlist(meas_month,6,7,8)
replace season = 4 if inlist(meas_month,9,10,11)
replace season = 9 if missing(meas_month)

label define seasonlbl 1 "Winter" 2 "Spring" 3 "Summer" 4 "Fall" 9 "Missing date", replace
label values season seasonlbl
label variable season "Season of measurement"

tab season, missing


*-----------------------------------------------------
* 6d) Encode categorical variables
*-----------------------------------------------------

encode gender, gen(gender_num)
label variable gender_num "Gender (numeric)"

encode writingpreference, gen(hand_pref_num)
label variable hand_pref_num "Preferred writing hand (numeric)"


*-----------------------------------------------------
* 6e) Body type categories (sex-specific)
*-----------------------------------------------------

capture drop ht_female ht_male ht_tertile body_type

xtile ht_female = stature if gender=="Female" & !missing(stature), n(3)
xtile ht_male   = stature if gender=="Male"   & !missing(stature), n(3)

gen ht_tertile = .
replace ht_tertile = ht_female if gender=="Female"
replace ht_tertile = ht_male   if gender=="Male"

drop ht_female ht_male
label variable ht_tertile "Height tertile within sex"

gen body_type = .
replace body_type = 1 if bmi < 25 & ht_tertile==1
replace body_type = 2 if bmi < 25 & inlist(ht_tertile,2,3)
replace body_type = 3 if bmi >=25 & bmi <30
replace body_type = 4 if bmi >=30
replace body_type = 9 if missing(bmi) | missing(ht_tertile)

label define bodylbl 1 "Lean-short" 2 "Lean-tall" 3 "Overweight" 4 "Obese" 9 "Missing info", replace
label values body_type bodylbl
label variable body_type "Body type category"

tab body_type, missing


*-----------------------------------------------------
* 6f) Estimated unisex T-shirt size
*-----------------------------------------------------

gen tshirt_size = .
replace tshirt_size = 1 if chestcircumference_cm < 86
replace tshirt_size = 2 if chestcircumference_cm >= 86  & chestcircumference_cm < 94
replace tshirt_size = 3 if chestcircumference_cm >= 94  & chestcircumference_cm < 102
replace tshirt_size = 4 if chestcircumference_cm >= 102 & chestcircumference_cm < 110
replace tshirt_size = 5 if chestcircumference_cm >= 110 & chestcircumference_cm < 118
replace tshirt_size = 6 if chestcircumference_cm >= 118
replace tshirt_size = 9 if missing(chestcircumference_cm)

label define tshlbl 1 "XS" 2 "S" 3 "M" 4 "L" 5 "XL" 6 "XXL" 9 "Missing chest", replace
label values tshirt_size tshlbl
label variable tshirt_size "Estimated unisex T-shirt size"

tab tshirt_size, missing


*-----------------------------------------------------
* Step 7: Label variables and categorical values
*-----------------------------------------------------

* Label key variables
label variable age "Age in years"
label variable weightkg "Weight (kg)"
label variable stature "Height (mm)"
label variable waistcircumference "Waist circumference (mm)"
label variable chestcircumference "Chest circumference (mm)"
label variable date "Measurement date"

* Label categorical variables already created
label variable suspect_flag "Suspect or unreasonable value (1=yes)"
label variable possible_dup "Possible duplicate observation (1=yes)"
label variable bmi_cat "BMI category (WHO)"
label variable season "Season of measurement"
label variable gender_num "Gender (numeric)"
label variable hand_pref_num "Preferred writing hand (numeric)"
label variable body_type "Body type category"
label variable tshirt_size "Estimated unisex T-shirt size"

* Yes/No value labels
label define yesno 0 "No" 1 "Yes", replace
label values suspect_flag yesno
label values possible_dup yesno

* Season labels
label define seasonlbl 1 "Winter" 2 "Spring" 3 "Summer" 4 "Fall" 9 "Missing date", replace
label values season seasonlbl

* BMI labels
label define bmilbl 1 "Underweight" 2 "Normal weight" 3 "Overweight" 4 "Obese" 9 "Missing BMI", replace
label values bmi_cat bmilbl

* Body type labels
label define bodylbl 1 "Lean-short" 2 "Lean-tall" 3 "Overweight" 4 "Obese" 9 "Missing info", replace
label values body_type bodylbl

* T-shirt size labels (include missing)
label define tshlbl 1 "XS" 2 "S" 3 "M" 4 "L" 5 "XL" 6 "XXL" 9 "Missing chest", replace
label values tshirt_size tshlbl


* Step 8a Generate summary statistics

*-----------------------------------------------------
* 8a-1) Summary statistics (use cm variables consistently)
*-----------------------------------------------------

* Trunk circumference / breadth (cm)
summarize chestcircumference_cm waistcircumference_cm ///
          hipbreadth_cm hipbreadthsitting_cm bicristalbreadth_cm, detail

* Stature-related + reach/length (cm)
summarize stature_cm kneeheightmidpatella_cm cervicaleheight_cm ///
          trochanterionheight_cm functionalleglength_cm ///
          footlength_cm thumbtipreach_cm span_cm, detail

* Weight (kg)
summarize weightkg, detail


*-----------------------------------------------------
* Step 8a: Missing values by anthropometric variable
*-----------------------------------------------------

misstable summarize ///
    chestcircumference_cm waistcircumference_cm ///
    hipbreadth_cm hipbreadthsitting_cm bicristalbreadth_cm ///
    stature_cm kneeheightmidpatella_cm cervicaleheight_cm ///
    trochanterionheight_cm functionalleglength_cm ///
    footlength_cm thumbtipreach_cm span_cm ///
    weightkg

*-----------------------------------------------------
* Step 8b: Suspect value counts (by variable)
*-----------------------------------------------------

count if stature_cm < 140 | stature_cm > 210
display "Stature (cm) suspect count = " r(N)

count if weightkg < 40 | weightkg > 200
display "Weight (kg) suspect count = " r(N)

count if waistcircumference_cm < 60 | waistcircumference_cm > 150
display "Waist circumference (cm) suspect count = " r(N)

count if chestcircumference_cm < 70 | chestcircumference_cm > 160
display "Chest circumference (cm) suspect count = " r(N)

count if span_cm < 130 | span_cm > 230
display "Arm span (cm) suspect count = " r(N)

count if footlength_cm < 18 | footlength_cm > 35
display "Foot length (cm) suspect count = " r(N)

count if thumbtipreach_cm > 120
display "Thumb tip reach (cm) suspect count (>120 cm) = " r(N)

*-----------------------------------------------------
* 8a-4) (Optional) Show overall suspect_flag frequency
*-----------------------------------------------------
tabulate suspect_flag

*-----------------------------------------------------
* Step 8b: Percent of total height attributable to hip height
*-----------------------------------------------------

*-----------------------------------------------------
* FIGURE 1. Percentage of Total Height Attributable to Hip Height by Sex
*-----------------------------------------------------



* Create percentage variable
gen hip_height_pct = (trochanterionheight / stature) * 100 ///
    if !missing(trochanterionheight, stature) & stature > 0
label variable hip_height_pct "Height to hip (% of total stature)"

* Boxplot (black & white, publication-ready)
set scheme s1mono

graph box hip_height_pct, over(gender) ///
    title("Fig 1. Percentage of Total Height Attributable to Hip Height by Sex", ///
          size(medsmall)) ///
    ytitle("Height to hip (% of total stature)") ///
    ylabel(45(5)60, angle(0)) ///
    graphregion(color(white)) ///
    plotregion(color(white)) ///
    note("Percent = (trochanterionheight ÷ stature) × 100.", size(small))

* Export figure
graph export "Fig1_hip_height_pct_by_sex.png", replace width(2000)

*-----------------------------------------------------
* Step 9a: Correlation between stature-related measures
*-----------------------------------------------------

* Correlation matrix (pairwise, excludes missing)
pwcorr stature_cm kneeheightmidpatella cervicaleheight ///
       trochanterionheight functionalleglength ///
       footlength span, sig obs
	   *-----------------------------------------------------
* Figure 2: Relationship between measured height and cervicale height
twoway (scatter stature_cm cervicaleheight_cm, ///
           msize(vsmall)) ///
       (lfit stature_cm cervicaleheight_cm), ///
       title("Fig 2: Relationship Between Stature and Cervicale Height") ///
       xtitle("Cervicale height (cm)") ///
       ytitle("Stature (cm)") ///
       note("Pearson r = 0.99, p < 0.001")
 
*---------------------------------------------
* Correlations with stature, stratified by sex
*---------------------------------------------

* Females
pwcorr stature_cm kneeheightmidpatella_cm cervicaleheight_cm ///
       trochanterionheight_cm functionalleglength_cm ///
       footlength_cm span_cm ///
       if gender=="Female", sig obs

* Males
pwcorr stature_cm kneeheightmidpatella_cm cervicaleheight_cm ///
       trochanterionheight_cm functionalleglength_cm ///
       footlength_cm span_cm ///
       if gender=="Male", sig obs
*-----------------------------------------------------
* Step 9d: Self-reported vs measured weight
*-----------------------------------------------------

* Difference between self-reported and measured weight

capture drop weight_diff
gen weight_diff = weightlbs - (weightkg * 2.20462)
label variable weight_diff "Self-reported minus measured weight (lbs)"


* Describe distribution of the difference
summarize weight_diff, detail

*-----------------------------------------------------
* Figure: Difference between self-reported and measured weight by sex
*-----------------------------------------------------

set scheme s1mono

graph box weight_diff if abs(weight_diff) <= 50, over(gender) ///
    title("Fig 3: Difference Between Self-Reported and Measured Weight by Sex", ///
          size(medsmall) margin(medium)) ///
    ytitle("Self-reported − measured weight (lbs)", ///
           size(small) margin(medium)) ///
    ylabel(-50(10)50, labsize(small) angle(0)) ///
    note("Negative values indicate under-reporting of weight." ///
         "Figure restricted to |difference| ≤ 50 lbs for visualization.", ///
         size(vsmall)) ///
    graphregion(color(white) margin(l+12 r+6 t+6 b+6)) ///
    plotregion(margin(medium))
	
*-----------------------------------------------------*
* 4.2(c) Self-reported height vs measured height (1 fig)
*-----------------------------------------------------*

* 1) Create measured height in inches (stature_cm is measured)
* stature_cm is in cm → inches = cm / 2.54
capture drop height_meas_in height_diff
gen double height_meas_in = stature_cm/2.54 if !missing(stature_cm)
label var height_meas_in "Measured height (inches)"

* 2) Difference = self-reported minus measured (inches)
* heightin is self-reported in inches in ANSUR II
gen double height_diff = heightin - height_meas_in ///
    if !missing(heightin, height_meas_in)
label var height_diff "Self-reported minus measured height (inches)"

* 3) Describe distribution of the difference
summarize height_diff, detail

* 4) One figure: scatter of self-reported vs measured height
set scheme s1mono
twoway ///
 (scatter heightin height_meas_in, msize(vsmall) ) ///
 (lfit heightin height_meas_in), ///
 title("Fig 4:Self-Reported vs Measured Height", size(medsmall)) ///
 xtitle("Measured height (inches)") ///
 ytitle("Self-reported height (inches)") ///
 note("Each point is one person. Line shows best-fit relationship.", size(small)) ///
 graphregion(color(white)) plotregion(color(white))
 
*******************************************************
* 4.3(a) Relationship between derived body type and weight/BMI
*******************************************************

*-------------------------------*
* 0) Check body_type
*-------------------------------*
tab body_type, missing
label list bodylbl

*-------------------------------*
* 1) Comparison tables
*-------------------------------*
tabstat weightkg bmi, by(body_type) stat(n median iqr) col(stat)
tabstat weightkg bmi, by(body_type) stat(n mean sd median iqr min max) col(stat)

*-------------------------------*
* 2) Create plotting-only variables (outliers removed for visualization)
*-------------------------------*
capture drop weightkg_plot bmi_plot
gen weightkg_plot = weightkg
replace weightkg_plot = . if weightkg > 250

gen bmi_plot = bmi
replace bmi_plot = . if bmi > 60

label variable weightkg_plot "Weight (kg) – cleaned for plots"
label variable bmi_plot     "BMI (kg/m^2) – cleaned for plots"

*-------------------------------*
* 3) Weight boxplot (larger text)
*-------------------------------*
graph box weightkg_plot if inlist(body_type,1,2,3,4), ///
    over(body_type, label(angle(30) labsize(medium))) ///
    title("Weight (kg) by Derived Body Type", size(large)) ///
    ytitle("Weight (kg)", size(medium)) ///
    ylabel(40(20)140, labsize(medium)) ///
    yscale(range(35 145)) ///
    note("Extreme outliers removed for visualization (weight > 250 kg)", size(small)) ///
    graphregion(margin(l=10 r=10 t=10 b=14)) ///
    plotregion(margin(l=5 r=5 t=5 b=5)) ///
    ysize(5) xsize(5.5) ///
    name(weight_plot, replace)

*-------------------------------*
* 4) BMI boxplot (larger text)
*-------------------------------*
graph box bmi_plot if inlist(body_type,1,2,3,4), ///
    over(body_type, label(angle(30) labsize(medium))) ///
    title("BMI (kg/m²) by Derived Body Type", size(large)) ///
    ytitle("BMI (kg/m²)", size(medium)) ///
    ylabel(15(5)50, labsize(medium)) ///
    yscale(range(14 52)) ///
    note("Extreme outliers removed for visualization (BMI > 60)", size(small)) ///
    graphregion(margin(l=10 r=10 t=10 b=14)) ///
    plotregion(margin(l=5 r=5 t=5 b=5)) ///
    ysize(5) xsize(5.5) ///
    name(bmi_plot, replace)

*-------------------------------*
* 5) Combine panels (larger main title)
*-------------------------------*
graph combine weight_plot bmi_plot, ///
    title("Fig 5: Distributions of Weight and BMI by Derived Body Type", size(large)) ///
    col(2) ///
    imargin(8 8 8 8) ///
    xsize(11) ysize(5.5) ///
    name(fig_bodytype_final, replace)

*-------------------------------*
* 6) Export high-resolution figure
*-------------------------------*
graph export "Figure_Weight_BMI_BodyType_FINAL.png", replace width(3200)

*-------------------------------*
* 7) Optional: Nonparametric tests
*-------------------------------*
kwallis weightkg_plot if inlist(body_type,1,2,3,4), by(body_type)
kwallis bmi_plot     if inlist(body_type,1,2,3,4), by(body_type)

*******************************************************
* Table 5a: Association between Age and BMI by Sex
*******************************************************

*-------------------------------*
* 0) Basic checks
*-------------------------------*
summarize bmi age gender_num
tab gender_num

*-------------------------------*
* 1) TABLE 5a: Association between BMI and Age by Sex
* Continuous vs continuous → correlation
*-------------------------------*

by gender_num, sort: pwcorr bmi age, sig obs

*******************************************************
* Figure 5a: BMI vs Age, stratified by sex (B&W)
* Note included in figure
*******************************************************

*-------------------------------*
* Create plotting-only BMI variable
*-------------------------------*
capture drop bmi_plot
gen bmi_plot = bmi
replace bmi_plot = . if bmi > 60

*-------------------------------*
* Female panel
*-------------------------------*
twoway ///
    (scatter bmi_plot age if gender_num==2, ///
        msymbol(O) msize(small) mcolor(black)) ///
    (lfit bmi_plot age if gender_num==2, ///
        lcolor(black) lpattern(solid)), ///
    title("BMI vs Age (Females)", size(medium)) ///
    ytitle("BMI (kg/m^2)", size(medium)) ///
    xtitle("Age (years)", size(medium)) ///
    ylabel(15(5)50, labsize(medium)) ///
    note("Extreme BMI values (>60 kg/m^2) excluded for visualization only", size(medium)) ///
    graphregion(margin(l=10 r=10 t=10 b=14)) ///
    plotregion(margin(l=5 r=5 t=5 b=5)) ///
    name(bmi_age_female_bw, replace)

*-------------------------------*
* Male panel
*-------------------------------*
twoway ///
    (scatter bmi_plot age if gender_num==1, ///
        msymbol(circle) msize(small) mcolor(black)) ///
    (lfit bmi_plot age if gender_num==1, ///
        lcolor(black) lpattern(dash)), ///
    title("BMI vs Age (Males)", size(medium)) ///
    ytitle("BMI (kg/m^2)", size(medium)) ///
    xtitle("Age (years)", size(medium)) ///
    ylabel(15(5)50, labsize(medium)) ///
    note("Extreme BMI values (>60 kg/m^2) excluded for visualization only", size(medium)) ///
    graphregion(margin(l=10 r=10 t=10 b=14)) ///
    plotregion(margin(l=5 r=5 t=5 b=5)) ///
    name(bmi_age_male_bw, replace)

*-------------------------------*
* Combine panels
*-------------------------------*
graph combine bmi_age_female_bw bmi_age_male_bw, ///
    col(2) ///
    title("Fig 6: Association Between BMI and Age, Stratified by Sex", size(large)) ///
    imargin(8 8 8 8) ///
    xsize(11) ysize(5.5) ///
    name(fig_bmi_age_by_sex_bw, replace)

*-------------------------------*
* Export figure
*-------------------------------*
graph export "Figure_5a_BMI_Age_by_Sex_BW.png", replace width(3200)

*******************************************************
* 4.3(b) BMI vs Age (CATEGORICAL), stratified by sex
* NCHS age categories: 18–24, 25–44, 45–64, 65+
* Output: 1 table + 1–2 figures
*******************************************************

*-----------------------------------------------------*
* 1) Create NCHS age categories (18–24, 25–44, 45–64, 65+)
*-----------------------------------------------------*
capture drop age_cat
gen byte age_cat = .
replace age_cat = 1 if age >= 18 & age <= 24
replace age_cat = 2 if age >= 25 & age <= 44
replace age_cat = 3 if age >= 45 & age <= 64
replace age_cat = 4 if age >= 65 & age < .

label define agelbl 1 "18–24" 2 "25–44" 3 "45–64" 4 "65+", replace
label values age_cat agelbl
label var age_cat "Age category (NCHS)"

* Check age categories (includes missing if any)
tab age_cat, missing
tab bmi_cat, missing
tab sex, missing

*-----------------------------------------------------*
* 3) Create/standardize sex variable for stratification
*    dataset has gender_num (numeric). Rename it to sex.
*-----------------------------------------------------*


capture drop sex
rename gender_num sex

* Label sex (assumes 1=Male, 2=Female)
label define sexlbl 1 "Male" 2 "Female", replace
label values sex sexlbl
label var sex "Sex"

* Check sex
tab sex, missing
*-----------------------------------------------------*
* 5) TABLE (1): BMI category by age category, stratified by sex
*    Row % = BMI distribution within each age group
*-----------------------------------------------------*
*******************************************************
* Females
*******************************************************
tab age_cat bmi_cat if sex==2, row chi2

*******************************************************
* Males
*******************************************************
tab age_cat bmi_cat if sex==1, row chi2

*******************************************************
* HEATMAPS: BMI Category × Age Group (NCHS), by Sex
* (Percent within each age group)
*******************************************************

*-----------------------------------------------------*
* 0) Install required packages (run once)
*-----------------------------------------------------*
cap which heatplot
if _rc ssc install heatplot, replace

cap which colorpalette
if _rc ssc install palettes, replace

cap which colrspace
if _rc ssc install colrspace, replace

*-----------------------------------------------------*
* 1) Build percent dataset for heatmaps
*    (Row % within each age group, by sex)
*-----------------------------------------------------*
preserve

keep if !missing(sex, age_cat, bmi_cat)

* Exclude Missing BMI from the FIGURE (keep it in tables)
drop if bmi_cat==9

* Count within (sex × age_cat × bmi_cat)
contract sex age_cat bmi_cat, freq(n)

* Total within (sex × age_cat)
bys sex age_cat: egen total_age = total(n)

* Row percent within age group
gen pct = 100 * n / total_age
label var pct "Row % within age group"


*-----------------------------------------------------*
* 2) FEMALES heatmap (sex==2)
*-----------------------------------------------------*
heatplot pct age_cat bmi_cat if sex==2, ///
    values(format(%3.1f) color(black) size(small)) ///
    ylab(1 "18–24" 2 "25–44" 3 "45–64" 4 "65+", angle(0)) ///
    xlab(1 "Under" 2 "Normal" 3 "Over" 4 "Obese", angle(30)) ///
    title("Females", size(medsmall)) ///
    xtitle("BMI Category (WHO)", size(small)) ///
    ytitle("Age Group (NCHS)", size(small)) ///
    legend(off) ///
    name(hm_female7, replace)

*-----------------------------------------------------*
* 3) MALES heatmap (sex==1)
*-----------------------------------------------------*
heatplot pct age_cat bmi_cat if sex==1, ///
    values(format(%3.1f) color(black) size(small)) ///
    ylab(1 "18–24" 2 "25–44" 3 "45–64" 4 "65+", angle(0)) ///
    xlab(1 "Under" 2 "Normal" 3 "Over" 4 "Obese", angle(30)) ///
    title("Males", size(medsmall)) ///
    xtitle("BMI Category (WHO)", size(small)) ///
    ytitle("Age Group (NCHS)", size(small)) ///
    legend(off) ///
    name(hm_male7, replace)

*-----------------------------------------------------*
* 4) Combine + export
*-----------------------------------------------------*
graph combine hm_female7 hm_male7, col(2) ///
    title("Figure 7: BMI Category by Age Group (NCHS), Stratified by Sex", size(medsmall)) ///
    note("Cells show row percentages within age group; missing BMI excluded from figure.", size(vsmall)) ///
    name(fig7_heatmap_bmi_age_by_sex, replace)

graph export "Figure7_Heatmap_BMI_by_AgeGroup_by_Sex.png", replace width(3200)

restore

* Save the final analytic dataset
save "ansur_analytic_dataset.dta", replace

* Confirm what is in the final dataset
describe
count

* Close the log file
log close


*******************************************************
* End
*******************************************************




