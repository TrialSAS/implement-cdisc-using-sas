/*----------------------------------------------------------------------
 * Adapted from DM.sas (TrialSAS/implement-cdisc-using-sas), the repo's
 * primary script: it builds the SDTM DM and SUPPDM datasets from raw
 * demographic/dosing data.
 *
 * Two substitutions were needed to run it standalone (both are input
 * substitutions only -- DM.sas's own derivation logic below the "DERIVE
 * THE MAJORITY OF SDTM DM VARIABLES" banner, lines 58-133 of the
 * original, is byte-for-byte unchanged):
 *
 * 1. %include "...common.sas" and its D:\SASShare\... libnames are
 *    replaced with local WORK-backed libnames.
 *
 * 2. %make_empty_dataset and %make_sort_order (both copied verbatim
 *    from macros/) each open with a PROC IMPORT (dbms=excelcs) against
 *    SDTM_METADATA.xlsx, which needs Excel PC Files Server and isn't
 *    reproducible outside the author's Windows/SAS setup. Both PROC
 *    IMPORT calls are skipped; in their place, _temp is built directly
 *    from an inline DATA step carrying the exact DOMAIN/VARNUM/
 *    VARIABLE/TYPE/LENGTH/KEYSEQUENCE rows that the workbook's own
 *    VARIABLE_METADATA sheet defines for DM (23 vars) and SUPPDM (10
 *    vars) -- read directly out of appendix-a/SDTM_METADATA.xlsx.
 *    Everything downstream of that substitution (the PROC SORT, the
 *    attrib/keepstring-building loops) is the macros' own logic,
 *    unchanged.
 *
 * The format library (sex_demographic_gender, race_demographic_race,
 * armcd_demographic_trt, arm_demographic_trt) that DM.sas's PUT() calls
 * reference is built the same way: real CODELISTS values from the same
 * workbook (CODELISTNAME=SEX/RACE/ARMCD/ARM, sourcedataset=demographic),
 * via PROC FORMAT instead of macros/make_codelist_formats.sas's own
 * PROC IMPORT + CNTLIN (same reason: dbms=excelcs).
 *--------------------------------------------------------------------*/
libname source "%sysfunc(pathname(work))";
libname library "%sysfunc(pathname(work))";
libname target "%sysfunc(pathname(work))";

**** FORMAT LIBRARY (from SDTM_METADATA.xlsx CODELISTS sheet,
     sourcedataset=demographic -- same values DM.sas's PUT() calls need);
proc format library=library;
  value sex_demographic_gender
    1 = "M"
    2 = "F"
    . = "U";
  value race_demographic_race
    1 = "WHITE"
    2 = "BLACK OR AFRICAN AMERICAN"
    3 = "ASIAN";
  value armcd_demographic_trt
    1 = "ALG123"
    0 = "PLACEBO";
  value arm_demographic_trt
    1 = "Analgezia HCL 30 mg"
    0 = "Placebo";
run;
options fmtsearch=(library);

**** SOURCE DATA (subset of appendix-a/demographic.sas and dosing.sas --
     same synthetic teaching data, subjects 101-106);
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
;
run;

data source.dosing;
label subject  = "Subject Number"
      startdt  = "Dosing start date"
      enddt    = "Dosing end date"
      dailydose= "Daily dose taken (pills)"
      uniqueid = "Company Wide Subject ID";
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
105 04/20/2010 07/20/2010 2
105 07/21/2010 10/19/2010 1
106 04/01/2010 10/10/2010 2
;
run;

**** make_empty_dataset.sas, copied verbatim from macros/
     (the Excel import step is skipped -- see header comment above);
%macro make_empty_dataset(dataset=);

    ** sort the dataset by expected specified variable order;
    proc sort
      data=_temp;
	  where domain = "&dataset";
        by varnum;
    run;

    ** create keepstring macro variable and load metadata
    ** information into macro variables;
    %global &dataset.KEEPSTRING;
    data _null_;
      set _temp nobs=nobs end=eof;

        if _n_=1 then
          call symput("vars", compress(put(nobs,3.)));

        call symputx('var'    || compress(put(_n_, 3.)), variable);
        call symputx('label'  || compress(put(_n_, 3.)), label);
        call symputx('length' || compress(put(_n_, 3.)), put(length, 3.));

        ** valid ODM types include TEXT, INTEGER, FLOAT, DATETIME,
        ** DATE, TIME and map to SAS numeric or character;
        if upcase(type) in ("INTEGER", "FLOAT") then
          call symputx('type' || compress(put(_n_, 3.)), "");
        else if upcase(type) in ("TEXT", "DATE", "DATETIME", "TIME") then
          call symputx('type' || compress(put(_n_, 3.)), "$");
        else
          put "ERR" "OR: not using a valid ODM type.  " type=;

        ** create **KEEPSTRING macro variable;
        length keepstring $ 32767;
        retain keepstring;
        keepstring = compress(keepstring) || "|" || left(variable);
        if eof then
          call symputx(upcase(compress("&dataset" || 'KEEPSTRING')),
                       left(trim(translate(keepstring," ","|"))));
    run;

    ** create a 0-observation template data set used for assigning
    ** variable attributes to the actual data sets;
    data EMPTY_&dataset;
        %do i=1 %to &vars;
           attrib &&var&i label="&&label&i"
             %if "&&length&i" ne "" %then
               length=&&type&i.&&length&i... ;
           ;
           %if &&type&i=$ %then
             retain &&var&i '';
           %else
             retain &&var&i .;
           ;
        %end;
        if 0;
    run;

%mend make_empty_dataset;

**** make_sort_order.sas, copied verbatim from macros/
     (the Excel import step is skipped -- see header comment above);
%macro make_sort_order(dataset=);

    proc sort
	data=_temp;
	where keysequence ne . and domain="&dataset";
	by keysequence;
    run;

    %global &dataset.SORTSTRING;
    data _null_;
	set _temp end=eof;
	length domainkeys $ 200;
        retain domainkeys '';
        domainkeys = trim(domainkeys) || ' ' || trim(put(variable,8.));
        if eof then
          call symputx(compress("&dataset" || "SORTSTRING"), domainkeys);
    run;

%mend make_sort_order;

**** CREATE EMPTY DM DATASET CALLED EMPTY_DM
     (VARIABLE_METADATA rows for DOMAIN=DM, read from SDTM_METADATA.xlsx);
data _temp;
  length domain $ 8 variable $ 32 type $ 10 label $ 60;
  input domain $ varnum variable $ type $ length keysequence;
  datalines;
DM 1  STUDYID  text 15 1
DM 2  DOMAIN   text 2  .
DM 3  USUBJID  text 25 2
DM 4  SUBJID   text 7  .
DM 5  RFSTDTC  date 16 .
DM 6  RFENDTC  date 16 .
DM 7  RFXSTDTC date 16 .
DM 8  RFXENDTC date 16 .
DM 9  RFICDTC  date 16 .
DM 10 RFPENDTC date 16 .
DM 11 DTHDTC   date 16 .
DM 12 DTHFL    text 2  .
DM 13 SITEID   text 7  .
DM 14 BRTHDTC  date 16 .
DM 15 AGE      integer 8 .
DM 16 AGEU     text 10 .
DM 17 SEX      text 2  .
DM 18 RACE     text 80 .
DM 19 ARMCD    text 8  .
DM 20 ARM      text 40 .
DM 21 ACTARMCD text 8  .
DM 22 ACTARM   text 40 .
DM 23 COUNTRY  text 3  .
;
run;
data _temp;
  set _temp;
  label = variable;
run;

%make_empty_dataset(dataset=DM)

**** GET FIRST AND LAST DOSE DATE FOR RFSTDTC AND RFENDTC;
proc sort
  data=source.dosing(keep=subject startdt enddt)
  out=dosing;
    by subject startdt;
run;

**** FIRSTDOSE=FIRST DOSING AND LASTDOSE=LAST DOSING;
data dosing;
  set dosing;
    by subject;

    retain firstdose lastdose;

    if first.subject then
      do;
        firstdose = .;
        lastdose = .;
      end;

    firstdose = min(firstdose,startdt,enddt);
    lastdose = max(lastdose,startdt,enddt);

    if last.subject;
run;

**** GET DEMOGRAPHICS DATA;
proc sort
  data=source.demographic
  out=demographic;
    by subject;
run;

**** MERGE DEMOGRAPHICS AND FIRST DOSE DATE;
data demog_dose;
  merge demographic
        dosing;
    by subject;
run;

**** DERIVE THE MAJORITY OF SDTM DM VARIABLES;
options missing = ' ';
data dm;
  set EMPTY_DM
    demog_dose(rename=(race=_race));

    studyid = 'XYZ123';
    domain = 'DM';
    usubjid = left(uniqueid);
    subjid = put(subject,3.);
    rfstdtc = put(firstdose,yymmdd10.);
    rfendtc = put(lastdose,yymmdd10.);
    rfxstdtc = put(firstdose,yymmdd10.);
    rfxendtc = put(lastdose,yymmdd10.);
    rficdtc = put(icdate,yymmdd10.);
    rfpendtc = put(lastdoc,yymmdd10.);
    dthfl = 'N';
    siteid = substr(subjid,1,1) || "00";
    brthdtc = put(dob,yymmdd10.);
    age = floor ((intck('month',dob,firstdose) -
          (day(firstdose) < day(dob))) / 12);
    if age ne . then
      ageu = 'YEARS';
    sex = put(gender,sex_demographic_gender.);
    race = put(_race,race_demographic_race.);
    armcd = put(trt,armcd_demographic_trt.);
    arm = put(trt,arm_demographic_trt.);
    actarmcd = put(trt,armcd_demographic_trt.);
    actarm = put(trt,arm_demographic_trt.);
    country = "USA";
run;

**** DEFINE SUPPDM FOR OTHER RACE
     (VARIABLE_METADATA rows for DOMAIN=SUPPDM, read from SDTM_METADATA.xlsx);
data _temp;
  length domain $ 8 variable $ 32 type $ 10 label $ 60;
  input domain $ varnum variable $ type $ length keysequence;
  datalines;
SUPPDM 1  STUDYID  text 15  1
SUPPDM 2  RDOMAIN  text 2   2
SUPPDM 3  USUBJID  text 25  3
SUPPDM 4  IDVAR    text 8   4
SUPPDM 5  IDVARVAL text 200 5
SUPPDM 6  QNAM     text 8   6
SUPPDM 7  QLABEL   text 40  .
SUPPDM 8  QVAL     text 200 .
SUPPDM 9  QORIG    text 20  .
SUPPDM 10 QEVAL    text 8   .
;
run;
data _temp;
  set _temp;
  label = variable;
run;

**** CREATE EMPTY SUPPDM DATASET CALLED EMPTY_SUPPDM;
%make_empty_dataset(dataset=SUPPDM)

data suppdm;
  set EMPTY_SUPPDM
      dm;

    keep &SUPPDMKEEPSTRING;

    **** OUTPUT OTHER RACE AS A SUPPDM VALUE;
    if orace ne '' then
      do;
        rdomain = 'DM';
        qnam = 'RACEOTH';
        qlabel = 'Race, Other';
        qval = left(orace);
        qorig = 'CRF Page 1';
        output;
      end;

    **** OUTPUT RANDOMIZATION DATE AS SUPPDM VALUE;
    if randdt ne . then
      do;
        rdomain = 'DM';
        qnam = 'RANDDTC';
        qlabel = 'Randomization Date';
        qval = left(put(randdt,yymmdd10.));
        qorig = 'CRF Page 1';
        output;
      end;
run;

**** SORT DM ACCORDING TO METADATA AND SAVE PERMANENT DATASET;
data _temp;
  length domain $ 8 variable $ 32 type $ 10 label $ 60;
  input domain $ varnum variable $ type $ length keysequence;
  datalines;
DM 1  STUDYID  text 15 1
DM 3  USUBJID  text 25 2
;
run;
%make_sort_order(dataset=DM)

proc sort
  data=dm(keep = &DMKEEPSTRING)
  out=target.dm;
    by &DMSORTSTRING;
run;

**** SORT SUPPDM ACCORDING TO METADATA AND SAVE PERMANENT DATASET;
data _temp;
  length domain $ 8 variable $ 32 type $ 10 label $ 60;
  input domain $ varnum variable $ type $ length keysequence;
  datalines;
SUPPDM 1 STUDYID text 15 1
SUPPDM 2 RDOMAIN text 2  2
SUPPDM 3 USUBJID text 25 3
SUPPDM 4 IDVAR   text 8  4
SUPPDM 5 IDVARVAL text 200 5
SUPPDM 6 QNAM    text 8  6
;
run;
%make_sort_order(dataset=SUPPDM)

proc sort
  data=suppdm
  out=target.suppdm;
    by &SUPPDMSORTSTRING;
run;

proc print data=target.dm label noobs;
  var usubjid subjid rfstdtc age ageu sex race armcd arm siteid country;
  title "SDTM target.dm (implement-cdisc-using-sas)";
run;

proc print data=target.suppdm noobs;
  title "SDTM target.suppdm (implement-cdisc-using-sas)";
run;
