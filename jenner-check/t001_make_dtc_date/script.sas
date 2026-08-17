/*----------------------------------------------------------------------
 * Caller for macros/make_dtc_date.sas from TrialSAS/implement-cdisc-using-sas.
 * The macro definition below is copied verbatim from the repo. This data
 * step exercises it the way DM.sas and the appendix-a scripts do: building
 * SDTM --DTC date/time strings (e.g. RFSTDTC, BRTHDTC) from separate date
 * part variables, the same shape the repo's demographic.sas and dosing.sas
 * datalines carry (subject, dob, randdt, icdate ... one row per subject).
 *
 * NOTE: This macro must have SAS OPTIONS MISSING = ' ' set before it is
 * called to handle missing date parts properly.
 *--------------------------------------------------------------------*/
options missing = ' ';

%macro make_dtc_date(dtcdate=, year=., month=., day=.,
                     hour=., minute=., second=.);

    ** in a series of if-then-else statements, determine where the
    ** smallest unit of date and time is present and then construct a DTC
    ** date based on the non-missing date variables.;

    if (&second ne .) then
        &dtcdate = put(&year,z4.) || "-" || put(&month,z2.) || "-"
                           || put(&day,z2.) || "T" || put(&hour,z2.) || ":"
                           || put(&minute,z2.) || ":" || put(&second,z2.);

    else if (&minute ne .) then
        &dtcdate = put(&year,z4.) || "-" || put(&month,z2.) || "-"
                           || put(&day,z2.) || "T" || put(&hour,z2.) || ":"
                           || put(&minute,z2.);

    else if (&hour ne .) then
        &dtcdate = put(&year,z4.) || "-" || put(&month,z2.) || "-"
                           || put(&day,z2.) || "T" || put(&hour,z2.);

    else if (&day ne .) then
        &dtcdate = put(&year,z4.) || "-" || put(&month,z2.) || "-"
                           || put(&day,z2.);

    else if (&month ne .) then
        &dtcdate = put(&year,z4.) || "-" || put(&month,z2.);

    else if (&year ne .) then
        &dtcdate = put(&year,z4.);

    else if (&year = .) then
        &dtcdate = "";

    ** remove duplicate blanks and replace space with a dash;
    if &dtcdate ne "" then
        &dtcdate = translate(trim(compbl(&dtcdate)),'-',' ');
%mend make_dtc_date;

**** SUBJECT-LEVEL SOURCE DATA, SHAPED LIKE appendix-a/demographic.sas;
data subjects;
  length subject 8 dob_y dob_m dob_d 8;
  input subject dob_y dob_m dob_d randdt_y randdt_m randdt_d icdate_y icdate_m;
  datalines;
101 1974 2  5  2010 4  2  2010 3
102 1946 11 2  2010 2  13 2010 2
105 1979 3  2  2010 4  20 2010 4
205 1978 5  13 2010 4  13 2010 4
;
run;

**** BUILD SDTM --DTC VARIABLES: BRTHDTC (full date), RANDDTC (full date),
     RFICDTC (year+month only -- exercises the macro's partial-date branch);
data dm_dates;
  length usubjid $ 11 brthdtc randdtc rficdtc $ 19;
  set subjects;

  usubjid = 'XYZ123-' || put(subject,3.);

  %make_dtc_date(dtcdate=brthdtc, year=dob_y, month=dob_m, day=dob_d)
  %make_dtc_date(dtcdate=randdtc, year=randdt_y, month=randdt_m, day=randdt_d)
  %make_dtc_date(dtcdate=rficdtc, year=icdate_y, month=icdate_m)

  keep usubjid brthdtc randdtc rficdtc;
run;

proc print data=dm_dates noobs;
  title "SDTM --DTC dates derived by make_dtc_date (implement-cdisc-using-sas)";
run;
