/*----------------------------------------------------------------------
 * Adapted from appendix-a/dosing.sas (TrialSAS/implement-cdisc-using-sas).
 * The original opens with %include "C:\common.sas" and writes to
 * source.dosing; here the %include and external libname are replaced
 * with a local WORK-backed libname so the script runs standalone. The
 * column INPUT spec, the MDY() date construction, and the DATALINES
 * (a subset of the original subjects) are unchanged, and PROC CONTENTS
 * at the end is the repo's own closing statement.
 *--------------------------------------------------------------------*/
libname source "%sysfunc(pathname(work))";

**** INPUT SAMPLE DOSING DATA;
data source.dosing;
label subject  = "Subject Number"
      startdt  = "Dosing start date"
      enddt    = "Dosing end date"
      dailydose= "Daily dose taken (pills)"
      uniqueid = "Company Wide Subject ID"
      startmm  = "Month of Start Dose"
      startdd  = "Day of Start Dose"
      startyy  = "Year of Start Dose"
      endmm    = "Month of End Dose"
      enddd    = "Day of End Dose"
      endyy    = "Year of End Dose";
input subject 1-3 startmm 5-6 startdd 8-9 startyy 11-14
      endmm 16-17 enddd 19-20 endyy 22-25 dailydose 27;
uniqueid = 'UNI' || put(subject,3.);
startdt = mdy(startmm, startdd , startyy);
enddt = mdy(endmm, enddd, endyy);
format startdt enddt mmddyy10.;
datalines;
101 04/02/2010 07/26/2010 2
101 07/31/2010 10/10/2010 3
102 02/13/2010 03/20/2010 2
102 03/25/2010 08/10/2010 1
103 05/16/2010 11/14/2010 1
104 01/02/2010 01/10/2010 2
104 01/15/2010 05/25/2010 1
104 05/26/2010 07/04/2010 2
105 04/20/2010 07/20/2010 2
105 07/21/2010 10/19/2010 1
106 04/01/2010 10/10/2010 2
;
run;

proc contents data=source.dosing;
run;

proc print data=source.dosing label noobs;
  var subject startdt enddt dailydose;
  title "SDTM source.dosing (implement-cdisc-using-sas)";
run;
