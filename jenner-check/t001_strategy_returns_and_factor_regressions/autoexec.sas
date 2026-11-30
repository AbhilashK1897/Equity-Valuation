/* cap input rows for the captured run */
options obs=100;

/* mock inputs standing in for the CRSP/Fama-French data the script reads */
libname my "%sysfunc(pathname(work))";

data my.factors_monthly;
  format dateff date9.;
  do i=0 to 15;
    dateff = intnx('month','01SEP2021'd,i,'end');
    if month(dateff)=12 then dateff = mdy(12,30,year(dateff));
    year = year(dateff);
    month = month(dateff);
    rf     = 0.0002 + 0.0001*cos(i);
    mktrf  = 0.02*sin(i*1.3) + 0.004;
    smb    = 0.012*cos(i*0.9);
    hml    = 0.015*sin(i*0.7+1);
    umd    = 0.018*cos(i*1.1+2);
    output;
  end;
  drop i;
run;

data gross_profit;
  set my.factors_monthly;
  exret = 0.006 + 0.5*mktrf + 0.3*hml + 0.004*sin(_n_*2.1);
run;
