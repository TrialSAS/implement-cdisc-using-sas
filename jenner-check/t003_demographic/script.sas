/*----------------------------------------------------------------------
 * Adapted from appendix-a/demographic.sas (TrialSAS/implement-cdisc-using-sas).
 * The original opens with %include "C:\common.sas" (defines the SOURCE
 * libname the study's raw datasets are saved to) and writes to
 * source.demographic. Here the %include and libname are replaced with a
 * local WORK libname assignment so the script runs standalone; every
 * PROC FORMAT value, every LABEL, every INPUT column spec and every row
 * of the DATALINES below are unchanged from the original.
 *--------------------------------------------------------------------*/
libname source "%sysfunc(pathname(work))";

proc format;
   value trt
      1 = "Active"
      0 = "Placebo";
   value gender
      1 = "Male"
      2 = "Female";
   value race
      1 = "White"
      2 = "Black"
      3 = "Other";
run;

**** INPUT SAMPLE DEMOGRAPHICS DATA;
data source.demographic;
label subject  = "Subject Number"
      trt      = "Treatment"
      gender   = "Gender"
      race     = "Race"
      orace    = "Oher Race Specify"
      dob      = "Date of Birth"
      uniqueid = "Company Wide Subject ID"
      randdt   = "Randomization Date"
      icdate   = "Informed Consent Date"
      lastdoc  = "Last date of contact";
input subject 1-3 trt 5 gender 7 race 9 orace $ 11-20 +1 dob mmddyy10. +1 randdt mmddyy10.
      +1 icdate mmddyy10. +1 lastdoc mmddyy10.;
uniqueid = 'UNI' || put(subject,3.);
format dob randdt icdate lastdoc mmddyy10.;
datalines;
101 0 1 3 LAOTIAN    02/05/1974 04/02/2010 03/28/2010 10/10/2010
102 1 2 1            11/02/1946 02/13/2010 02/07/2010 08/11/2010
103 1 1 2            05/01/1979 05/16/2010 05/12/2010 11/15/2010
104 0 2 1            05/01/1972 01/02/2010 12/28/2009 07/04/2010
105 1 1 3 CHINESE    03/02/1979 04/20/2010 04/15/2010 10/19/2010
106 0 2 1            05/01/1977 04/01/2010 03/27/2010 10/10/2010
201 1 1 3 JAPANESE   04/28/1949 06/11/2010 06/05/2010 12/12/2010
202 0 2 1            01/13/1967 02/23/2010 02/19/2010 07/20/2010
203 1 1 2            01/01/1971 06/10/2010 06/05/2010 12/10/2010
204 0 2 1            04/17/1950 02/03/2010 01/28/2010 08/05/2010
205 1 1 3 HMONG      05/13/1978 04/13/2010 04/10/2010 10/10/2010
206 1 2 1            02/09/1948 07/01/2010 06/25/2010 12/28/2010
;
run;

proc print data=source.demographic label noobs;
  format trt trt. gender gender. race race.;
  var subject trt gender race orace dob randdt;
  title "SDTM source.demographic (implement-cdisc-using-sas)";
run;
