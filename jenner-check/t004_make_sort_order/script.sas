/*----------------------------------------------------------------------
 * Adapted from macros/make_sort_order.sas (TrialSAS/implement-cdisc-using-sas).
 * The macro's own PROC IMPORT step (dbms=excelcs, reading SDTM_METADATA.xlsx)
 * needs the Excel PC Files Server and isn't reproducible outside the
 * author's Windows/SAS setup, so this bundle replaces just that one PROC
 * IMPORT with an inline DATA step carrying the same VARIABLE_METADATA
 * columns (DOMAIN, VARIABLE, KEYSEQUENCE) the workbook's own
 * VARIABLE_METADATA sheet defines for the DM domain -- everything after
 * the substitution (the PROC SORT, the DATA _NULL_/CALL SYMPUTX loop that
 * builds DMSORTSTRING) is the macro's logic, unchanged.
 *--------------------------------------------------------------------*/
%macro make_sort_order(metadatafile=,dataset=);

    %if &metadatafile ne %then %do;
        proc import
            datafile="&metadatafile"
            out=_temp
            dbms=excelcs
            replace;
            sheet="VARIABLE_METADATA";
        run;
    %end;

    proc sort
	data=_temp;
	where keysequence ne . and domain="&dataset";
	by keysequence;
    run;

    ** create **SORTSTRING macro variable;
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

**** STAND-IN FOR SDTM_METADATA.xlsx / VARIABLE_METADATA SHEET;
**** (same DOMAIN/VARIABLE/KEYSEQUENCE columns the macro's PROC IMPORT reads,
     restricted to the DM domain key sequence used by DM.sas);
data _temp;
  length domain $ 8 variable $ 32;
  input domain $ variable $ keysequence;
  datalines;
DM STUDYID   1
DM DOMAIN    .
DM USUBJID   2
DM SUBJID    .
DM RFSTDTC   .
DM RFENDTC   .
;
run;

%make_sort_order(metadatafile=, dataset=DM)

%put DMSORTSTRING=&DMSORTSTRING;

data dm_sort_check;
  length sortstring $ 200;
  sortstring = "&DMSORTSTRING";
run;

proc print data=dm_sort_check noobs;
  title "DMSORTSTRING built by make_sort_order (implement-cdisc-using-sas)";
run;
