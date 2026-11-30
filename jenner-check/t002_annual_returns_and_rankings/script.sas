**1. Create dataset - wide**;
data wide;
set gross_profit;
value_momentum = hml + umd;
gross_profit_plus_value = hml + exret;
label value_momentum ='Value plus Momentum';
label gross_profit_plus_value ='Gross profit plus Value';
run;

**2. Transpose wide to long **;
proc transpose data=wide out=long;
by dateff;
var mktrf hml smb umd value_momentum gross_profit_plus_value;
run;


**3. Creating dataset portfolio **;
data portfolio_temp (RENAME=(dateff=date _LABEL_=bin COL1=exret) KEEP=dateff _LABEL_ COL1);
set long;
run;

**4. Merge Portfolio and factors monthly **;
proc sql;
create table final_portfolio as
select a.*, a.exret + b.rf as ret,b.*
from portfolio_temp as a, my.factors_monthly as b
where a.date=b.dateff
order by bin,a.date;
quit;
** Question 5.1 **;

data final_portfolio_annual;
set final_portfolio;
where bin in ("Value plus Momentum", "Gross profit plus Value");
by bin;
if first.bin then cumret1=1;
if month=1 then cumret1=1;
if ret ne . then cumret1=cumret1*(1+ret);
else cumret1=cumret1;
cumret=cumret1-1;
retain cumret1;
format cumret percentn10.2 ; 
label cumret="Annual Cumulative Return";
run;

data final_portfolio_annual_summary;
set final_portfolio_annual;
if month=12;
run;

proc sort data=final_portfolio_annual_summary;
by year;
run;


proc print data=final_portfolio_annual_summary (keep=bin year cumret);
title1 "Comparison between the Strategies";
title2 "Annual Strategy Performance";
run;




proc transpose data=final_portfolio_annual_summary out=final_portfolio_annual_table (drop=_NAME_ _LABEL_);
by year;
var cumret;
id bin;
run;



proc print data=final_portfolio_annual_table ;
title "Annual returns comparison for both strategies";
run;

** Question 5.2 **;

proc sort data=final_portfolio_annual_summary;
by bin descending cumret;
run;

proc rank data=final_portfolio_annual_summary out=Ranked_annual_returns descending;
by bin;
var cumret;
ranks cumret_rank;
run;


proc sort data=Ranked_annual_returns out=Best_5_returns (keep= bin year cumret cumret_rank);
by bin;
where cumret_rank <=5;
run;

proc print data=Best_5_returns label;
title "5 Best annual returns";
run;


proc sort data=Ranked_annual_returns out=Worst_5_returns (keep= bin year cumret cumret_rank);
by bin descending cumret_rank;
where cumret_rank >=35;
run;

proc print data=Worst_5_returns label;
title "5 Worst annual returns";
run;

** Question 5.3 **;

proc sort data=final_portfolio_annual_summary;
by descending cumret;
run;

proc rank data=final_portfolio_annual_summary out=Ranked_annual_returns_overall descending;
var cumret;
ranks cumret_rank;
run;


proc sort data=Ranked_annual_returns_overall out=Best_5_returns_overall (keep= bin year cumret cumret_rank);
by descending cumret_rank;
where cumret_rank <=5;
run;



proc sort data=Ranked_annual_returns_overall out=Worst_5_returns_overall (keep= bin year cumret cumret_rank);
by cumret_rank;
where cumret_rank >75;
run;




proc sgplot data=Best_5_returns_overall;
title "Five Best Returns Overall";
vbar cumret_rank / response=cumret datalabel=bin;
run;

proc sgplot data=Worst_5_returns_overall;
title "Five Worst Returns Overall";
vbar cumret_rank / response=cumret datalabel=bin;
run;


** Question 5.4 **;

data final_portfolio_monthly;
set final_portfolio;
where bin in ("Value plus Momentum", "Gross profit plus Value");
by bin;
ind = 0;
if ret>0 then ind=1;
run;

proc sort data=final_portfolio_annual_summary ;
by bin;
run;

data final_portfolio_annually;
set final_portfolio_annual_summary;
where bin in ("Value plus Momentum", "Gross profit plus Value");
by bin;
ind = 0;
if cumret>0 then ind=1;
run;




proc sql;
create table return_indicators_monthly as
select distinct bin,
sum(ind)/count(month) as per_pos_months
from final_portfolio_monthly
group by bin
order by bin;
quit;

proc sql;
create table return_indicators_yearly as
select distinct bin,
sum(ind)/count(year) as per_pos_years
from final_portfolio_annually
group by bin
order by bin;
quit;


proc sql;
create table return_indicators_calculation as
select distinct a.bin, 
a.per_pos_months, 
b.per_pos_years
from return_indicators_monthly as a, return_indicators_yearly as b
where a.bin=b.bin
group by a.bin
order by a.bin;
quit;

data return_indicators_labelled;
set return_indicators_calculation;
label per_pos_months='% of Positive Months';
label per_pos_years='% of Positive Years';
run;

proc print data=return_indicators_labelled label;
title "Positive Return Months and Years (%)";
format per_pos_months per_pos_years percent10.2;
run;
