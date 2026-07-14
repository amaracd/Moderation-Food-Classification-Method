/* cap input rows for the captured run */
options obs=100;

/* Upstream driver options from ForPublish_1718_ACD.sas, minus the site-specific
   %INC SETTINGS.SAS and FOOTNOTE that reference an internal N: path. */
OPTIONS NOMPRINT NOSYMBOLGEN NONOTES;
OPTIONS NOFMTERR PAGENO=1 PS=50 LS=135;
