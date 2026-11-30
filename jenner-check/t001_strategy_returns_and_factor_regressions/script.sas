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


**5. Compound total returns for each bin and graph**;

data portfolio_graph;
set final_portfolio;
where bin in ("Value plus Momentum", "Gross profit plus Value");
by bin;

if first.bin then cumret1=10000;
if ret ne . then cumret1=cumret1*(1+ret);
else cumret1=cumret1;
cumret=cumret1-1;
retain cumret1;


format cumret1 dollar15.2 ; 
label cumret1="Value of Dollar Invested In Portfolio";

run;

*Graph Cumulative Performance with Log Scale;
proc sgplot data=portfolio_graph ;

   title 'Strategy comparsion: Cumulative Performance';
   footnote 'Log Scale';
   series x=date y=cumret1 / group=bin lineattrs=(thickness=2);
Xaxis type=time ;
Yaxis type=log logbase=10 logstyle=linear ; *log based scale;
     
run;

proc print data=portfolio_graph (keep= date bin cumret1) label;
where date='30DEC2022'd;
label
date='Portfolio on Date'
bin='Strategy'
cumret1='Portfolio Value';
format date date9.;
title1 "Comparison between the Strategies";
title2 "Portfolio Final Value";
run;



**6. Calculate Sharpe Ratios and Print **;

proc means data=final_portfolio n mean median std min max p1 skew ;
where bin in ("Value plus Momentum", "Gross profit plus Value");
by bin;
var ret ;
/* output out=mean_std mean= std= /autoname autolabel; */
run; 
*!EXAMINE THE RETURNS AND STANDARD DEVIATION;

proc means data=final_portfolio noprint;
where bin in ("Value plus Momentum", "Gross profit plus Value");
by bin;
var exret ;
output out=mean_std mean= std= /autoname autolabel; */
run; 


data sharpe;
set mean_std;

sharpe_ratio=exret_mean/exret_StdDev;
label 
exret_mean="Mean Excess Return"
exret_StdDev="Standard Deviation of Excess Returns"
sharpe_ratio="Sharpe Ratio"
;

format exret_mean exret_StdDev percentn10.2 sharpe_ratio 10.2;
drop _type_ _freq_;


run;

proc print noobs label;
title "Stratgey comparison: Sharpe Ratio by bin";
run;


** Question 4**;

*CAPM regression;
proc reg data = final_portfolio outest = CAPM_out edf noprint tableout;
by bin;
model exret = mktrf;
quit;

*CAPM clean up regression output;
data CAPM_out;
set CAPM_out;
where  _TYPE_ in ('PARMS','T') and bin in ("Value plus Momentum", "Gross profit plus Value"); *just keep Coefficients (Parms) and T-statistics (T);

*rescale intercept to percentage but only the PARMS, not T (Cant use percentage format because it would change T-stat also);
IF _TYPE_ ='PARMS' THEN intercept=intercept*100;

label 
intercept="Alpha: CAPM"
mktrf="Market Beta: CAPM"
;

format intercept mktrf 10.2;

keep bin _type_ intercept mktrf;

rename
intercept=alpha_capm
mktrf=mktrf_capm
;
run;


*Fama French 3 Factor;
proc reg data = final_portfolio outest = FF3_out edf noprint tableout;
by bin;
model exret = mktrf smb hml;
quit;


*FAMA FRENCH ALPHA AND BETAS*;
data FF3_out;
set FF3_out;
where  _TYPE_ in ('PARMS','T');

*rescale intercept to percentage but only the PARMS, not T;
IF _TYPE_ ='PARMS' THEN intercept=intercept*100;

label 
intercept="Alpha: FF3"
mktrf="Market Beta: FF3"
smb="SMB Beta"
hml="HML Beta"
;

format intercept mktrf smb hml 10.2;

keep bin _type_ intercept mktrf smb hml;

rename 
intercept=alpha_ff3
mktrf=mktrf_ff3
;

run;

