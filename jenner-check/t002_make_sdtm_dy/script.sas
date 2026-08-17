/*----------------------------------------------------------------------
 * Caller for macros/make_sdtm_dy.sas from TrialSAS/implement-cdisc-using-sas.
 * The macro definition below is copied verbatim from the repo. It takes
 * two SDTM --DTC dates (a baseline RFSTDTC and a --DTC to be evaluated,
 * e.g. LBDTC for labs) and derives the SDTM study day (--DY) variable.
 * This caller uses the exact example from the macro's own header comment
 * (date = LBDTC, refdate = RFSTDTC) against lab-visit dates shaped like
 * appendix-a/labs.sas (subject 101, visits at baseline/3mo/6mo in 2010).
 *--------------------------------------------------------------------*/
%macro make_sdtm_dy(refdate=RFSTDTC,date=);

    if length(&date) >= 10 and length(&refdate) >= 10 then
      do;
        if input(substr(%substr("&date",2,%length(&date)-3)dtc,1,10),yymmdd10.) >=
           input(substr(%substr("&refdate",2,%length(&refdate)-3)dtc,1,10),yymmdd10.) then
          %upcase(%substr("&date",2,%length(&date)-3))DY = input(substr(%substr("&date",2,%length(&date)-3)dtc,1,10),yymmdd10.) -
          input(substr(%substr("&refdate",2,%length(&refdate)-3)dtc,1,10),yymmdd10.) + 1;
        else
          %upcase(%substr("&date",2,%length(&date)-3))DY = input(substr(%substr("&date",2,%length(&date)-3)dtc,1,10),yymmdd10.) -
          input(substr(%substr("&refdate",2,%length(&refdate)-3)dtc,1,10),yymmdd10.);
      end;

%mend make_sdtm_dy;

**** LAB VISIT DATES, SHAPED LIKE appendix-a/labs.sas SUBJECT 101;
data lb;
  length usubjid $ 11 rfstdtc $ 10 lbdtc $ 10;
  input usubjid $ rfstdtc $ lbdtc $;
  datalines;
XYZ123-101 2010-04-02 2010-04-02
XYZ123-101 2010-04-02 2010-07-03
XYZ123-101 2010-04-02 2010-10-10
;
run;

data lb_dy;
  set lb;
  %make_sdtm_dy(refdate=RFSTDTC, date=LBDTC)
run;

proc print data=lb_dy noobs;
  title "SDTM LBDY derived by make_sdtm_dy (implement-cdisc-using-sas)";
run;
