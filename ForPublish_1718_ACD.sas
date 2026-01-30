/*************************************************************************************************/
*Moderation food classification method (For NHANES 17-18)
Requested by A. Channell Doig (05/05/2025)
**  Author(s):       HUI-LING CHEN                                         				 	 		
**  Created:         05/05/2025                                            				 	 		
**  Updated:         XX/XX/2025		                                         				 			
/* Source datasets include:
1.	NHANES individual foods files available at https://wwwn.cdc.gov/nchs/nhanes/
a.	Dr1iff
b.	Dr2iff
2.	FPED (Food Patterns Equivalents Database) available at https://www.ars.usda.gov/northeast-area/beltsville-md-bhnrc/beltsville-human-nutrition-research-center/food-surveys-research-group/docs/fped-databases/
a.	Fped_dr1iff
b.	Fped_dr2iff
3.	FNDDS (Food and Nutrient Data for Dietary Studies) available at https://www.ars.usda.gov
a.	Foodweights
b.	mainfooddesc 
*/
/* For foods with multiple subcodes where portion description = “quantity not specified”, calculate mean “quantity not specified” portionwt */ 
1.	In FNDDS Foodweights
i.	 Keep all observations where the value for the string variable “portion description”= “Quantity not specified” 
ii.	For any foodcode with multiple rows, calculate a summary variable by taking the mean of “Portion weight (g)” across all rows of each foodcode.
iii.	The resulting dataset should contain one row per foodcode (no duplicates), with the same number of unique values of foodcode as the original dataset.

/* Variable names and descriptions */
Variable name			Description														NHANES/FPED/FNDDS variable
DR1I_G_TOTAL			Food item total grains, oz equivalents							Y
DR1I_G_WHOLE			Food item whole grains, oz equivalents							Y
DR1IFIBE				Food item fiber, g												Y
DR1IGRMS				Food item mass, g												Y
DR1IKCAL				Energy intake for food item, kcal								Y
DR1ISODI				Amount sodium in food item, mg									Y
DR1ICARB				Food item carbohydrates, g										Y
DR1ISFAT				Food item saturated fat, g										Y
DR1ITFAT				Food item total fat, g											Y
DR1I_ADD_SUGARS			Food item added sugar, tsp										Y
FOODCODE				FNDDS numerical food code										Y
PORTIONWT				Food item standardized portion weight, g						Y
WWEIA_CATEGORY_NUMBER	What We Eat In America food category numerical indicator		Y
ASUG_PCTKCAL			Pct food energy (kcal) from added sugar	
CARBFIT_RATIO			Ratio of grams CHO / grams fiber for food item	
MF_ASUG					Food item meets added sugar threshold	
MF_FATBOTH				Food item meets either the total or saturated fat threshold	
MF_REFGRN				Food item meets refined grain threshold	
MF_SCORE				Food item meets >= 1 moderation food threshold	
MF_SCORECAT				Number of moderation food thresholds met by food item	
MF_SFAT	Food 			item meets saturated fat threshold	
MF_SODI	Food 			item meets MF sodium threshold	
MF_TFAT	Food 			item meets total fat threshold	
FAT_PCTWT				Percent of food weight (g) from total fat	
SFAT_PCTKCAL			Percent kcal from saturated fat in food item	
WHLREFGN_RATIO			Ratio of grams whole grains / grams refined grains for food item	
/*************************************************************************************************/

%LET PROJNAME=NHANES;
%LET BASEDIR=N:\DIPHRHBB\PEAS\Data - Updated\Analytic\;
%LET PGM=NHANES_ForPublish_1718;
%INC "&BASEDIR\SASPGM\SETTINGS.SAS"/SOURCE2;
FOOTNOTE "PGM: &BASEDIR\SASPGM\dataset programs\&PGM..SAS                          DATE: &SYSDATE9";
OPTIONS NOMPRINT NOSYMBOLGEN NONOTES;
OPTIONS NOFMTERR PAGENO=1 PS=50 LS=135;
OPTIONS OBS=MAX;

/********************************/
/*    NHANES_D1food_mf_1718     */
/********************************/

PROC SQL;
	CREATE TABLE FD AS 
		SELECT t1.SEQN, 
			t1.DR1IFDCD AS FOODCODE,
			t1.DR1I_G_TOTAL, 
			t1.DR1I_G_WHOLE, 
			t1.DR1I_ADD_SUGARS, 
			t1.WTDRD1, 
			t2.DR1IKCAL,
			t2.DR1ICARB,
			t2.DR1ISUGR, 
			t2.DR1IFIBE, 
			t2.DR1ITFAT, 
			t2.DR1ISFAT, 
			t2.DR1ISODI, 
			t2.DR1IGRMS,
			t2.DR1_030Z, 
			t2.DR1FS, 
			t2.DR1_040Z
				FROM nhaness.FPED_DR1IFF_1718 t1
			FULL JOIN nhaness.DR1IFF_J t2 ON (t1.SEQN = t2.SEQN) AND (t1.dr1iline = t2.dr1iline);
QUIT;
/*rows=112683, columns=17,*/
PROC SQL;
   CREATE TABLE NHANES AS 
   SELECT t1.*,
          t2.Portion_weight
      FROM WORK.FD t1
           LEFT JOIN FNDDSA.FNDDS1718_PORTIONWT t2 ON (t1.FOODCODE = t2.FOODCODE)
      ORDER BY t1.SEQN;
QUIT;

  /*Merge in the following variables by foodcode */
Proc import datafile="N:\DIPHRHBB\Nansel - projects\NHANES\Data\Source\2017-2018 FNDDS At A Glance - Foods and Beverages.xlsx" out=FB
	dbms=xlsx replace;
	SHEET="Food and Beverages";
	GETNAMES=NO;
	DATAROW=3;
run;

DATA FB1;
	SET FB (DROP=B C);
	RENAME A=FOODCODE;
	RENAME D=WWEIA_Category_number;
	RENAME E=WWEIA_Category_description;
	LABEL 

		D="WWEIA Category number"
		E="WWEIA Category description"
	;
RUN;
Proc import datafile="N:\DIPHRHBB\Nansel - projects\NHANES\Data\Source\nh1718.perfood.nova.csv" out=NOVA
	dbms=CSV replace;
Run;
PROC SQL;
   CREATE TABLE NHANES1 AS 
   SELECT t1.*, 
          t2.WWEIA_Category_number "WWEIA Category number", 
          t2.WWEIA_Category_description "WWEIA Category description",
		  t3.Propcal_Novag4 "Propcal Novag4",
		  t3.Propgram_Novag4 "Propgram Novag4",
          t4.RIDAGEYR
      FROM WORK.NHANES t1
           LEFT JOIN WORK.FB1 t2 ON (t1.FOODCODE = t2.FOODCODE)
		   LEFT JOIN WORK.nova t3 ON (t1.FOODCODE = t3.FOODCODE)
		   LEFT JOIN NHANESS.DEMO_J t4 ON (t1.SEQN = t4.SEQN)
		   ORDER BY T1.SEQN;
		   
QUIT;
/*rows=112683, columns=23*/

 /*Create variables for moderation food calculation*/
DATA NHANES2;
	SET NHANES1;

	/*sfat_pctkcal*/
	IF DR1IKCAL=0 THEN
		sfat_pctkcal=0;
	ELSE sfat_pctkcal=((DR1ISFAT *9)/ DR1IKCAL)*100;

	/*fat_pctwt*/
	IF DR1IGRMS=0 THEN
		fat_pctwt=0;
	ELSE fat_pctwt=(DR1ITFAT / DR1IGRMS)*100;

	/*asug_pctkcal*/
	IF DR1IKCAL=0 THEN
		asug_pctkcal=0;
	ELSE asug_pctkcal=((DR1I_ADD_SUGARS *16)/ DR1IKCAL)*100;

	/*carbfib_ratio*/
	IF DR1IFIBE=0 THEN
		carbfib_ratio=0;
	ELSE carbfib_ratio=(DR1ICARB/ DR1IFIBE);

	/*whlrefgn_ratio*/
	IF DR1I_G_TOTAL=0 THEN
		whlrefgn_ratio=0;
	ELSE whlrefgn_ratio=DR1I_G_WHOLE/ DR1I_G_TOTAL;
	LABEL
		sfat_pctkcal="Food item % kcal from saturated fat" 
		fat_pctwt="Food item % fat by weight"
		asug_pctkcal="Food item % kcal from added sugar"
		carbfib_ratio="Food item ratio of carbohydrate to fiber"  
		whlrefgn_ratio="Food item proportion of whole grains"
	;
RUN;
/*rows=112683, columns=28*/

/*Create variables for designating moderation foods*/
DATA NHANES3;
	SET NHANES2;

	/*mf_sodi*/
	IF dr1igrms=0 THEN
		mf_sodi=0;
	ELSE IF (dr1isodi*Portion_weight/dr1igrms) < 460 THEN mf_sodi= 0;
	ELSE IF (dr1isodi*Portion_weight/dr1igrms)>=460 THEN mf_sodi= 1;

	/*mf_refgrn*/
	IF whlrefgn_ratio >0.5 THEN
		mf_refgrn= 0;
	ELSE IF DR1I_G_TOTAL >0.50 AND carbfib_ratio>10 THEN mf_refgrn = 1;
	ELSE mf_refgrn= 0;

	/*mf_asug*/
	IF asug_pctkcal >=20 THEN
		mf_asug=1;
	ELSE IF asug_pctkcal < 20 THEN mf_asug=0;

	/*mf_sfat*/
	IF sfat_pctkcal < 20 THEN
		mf_sfat = 0;
	ELSE IF sfat_pctkcal >= 20 THEN mf_sfat= 1;

	/*mf_tfat*/
	IF fat_pctwt < 9 THEN
		mf_tfat= 0;
	ELSE IF fat_pctwt >= 9 THEN mf_tfat= 1;

	/*mf_score*/
	IF 6402<=WWEIA_CATEGORY_NUMBER<=6806 THEN DO;
		IF MAX(mf_sodi,mf_asug,mf_refgrn,mf_tfat)>0 THEN
			mf_score=1;
		ELSE mf_score=0;
	END;
	ELSE IF 5002<=WWEIA_CATEGORY_NUMBER<=5806 THEN DO;
		IF MAX(mf_sodi,mf_asug,mf_refgrn,mf_tfat,mf_sfat)>0 THEN
			mf_score=1;
		ELSE mf_score=0;
	END;
	ELSE IF MAX(mf_sodi,mf_asug,mf_refgrn,mf_sfat)>0 THEN mf_score=1;
	ELSE mf_score=0;

	IF FOODCODE IN(42102000,42106000,63105010,89902000) THEN
		mf_score= 0;

	IF WWEIA_Category_number IN(7502,7504,7506) then
		mf_score= 1;

	/*mf_fatboth*/
	IF (5002 <= WWEIA_Category_number <= 5806) THEN do;
		IF mf_tfat=1 OR mf_sfat=1 THEN
			mf_fatboth=1;
		ELSE mf_fatboth=0;
	END;

	/*mf_scorecat*/
	IF (6402 <= WWEIA_Category_number <= 6806) THEN
		mf_scorecat= mf_asug + mf_refgrn + mf_sodi + mf_tfat;
	ELSE IF( 5002 <= WWEIA_Category_number <= 5806) THEN mf_scorecat= mf_asug + mf_refgrn + mf_sodi + mf_fatboth;
	ELSE IF WWEIA_Category_number IN (7502,7504,7506) THEN mf_scorecat= 1 + mf_asug + mf_refgrn + mf_sodi + mf_sfat;
	ELSE  mf_scorecat=mf_asug + mf_refgrn + mf_sodi + mf_sfat;

	IF foodcode IN(42102000,42106000,63105010,89902000) then
		mf_scorecat= 0;
	LABEL
		mf_sodi="1 if >= 460 mg sodium per serving, 0 if <460 mg sodium per serving"
		mf_refgrn="1 if  less than 50% whole grain and over 10:1 carb to fiber, 0 if at less 50% whole grain or less than 10:1 carb to fiber "
		mf_asug="1 if more than 20% added sugar,,0 if  less than 20% added sugar"
		mf_sfat="1 if more than 20% saturated fat, 0 if  less than 20% saturated fat"
		mf_tfat="1 if  more than 9% fat by weight, 0 if  less than 9% fat by weight"
		mf_score="1 if  moderation, 0 if  not moderation"
		mf_fatboth="1 if total or saturated fat exceeds cutpoint, 0 if not"
		mf_scorecat="Number of moderation foods criteria met"
	;
RUN;
/*rows=112683, columns=36*/

/*calculate variables indicating the quantity of moderation foods consumed.*/
proc sql;
create table NHANES_D1food_mf_1718 as
select 
    *,
	sum(case when mf_score =1  then dr1ikcal else 0 end) as mf_dr1tkcal "total kcal from moderation foods",
    sum(case when mf_score =1  then dr1isodi else 0 end) as mf_dr1tsodi "Total sodium intake from moderation foods",
    sum(case when mf_score =1  then dr1i_add_sugars else 0 end) as mf_dr1tasug "Total grams added Sugar in MF",
    sum(mf_score) as mf_dr1tfoods "Total number of moderation foods per person"
from NHANES3
group by seqn;
quit;
/*rows=112683, columns=40*/

/***********************************/
/*   NHANES_D1food_mf_1718_total   */
/***********************************/
PROC SQL;
	CREATE TABLE NHANES_D1food_mf_1718_total AS 
		SELECT DISTINCT t1.SEQN, 
			t1.mf_dr1tkcal, 
			t1.mf_dr1tsodi, 
			t1.mf_dr1tasug, 
			t1.mf_dr1tfoods, 
			t2.DR1TKCAL, 
			t2.DR1TSODI, 
			t2.DR1TSUGR, 
			t2.DR1TFIBE, 
			t2.DR1TTFAT, 
			t2.DR1TSFAT, 
			(mf_dr1tkcal/dr1tkcal)*100 as mf_dr1pctkcal "% kcal from MF",
			(mf_dr1tsodi/ dr1tsodi)*100 as mf_dr1pctsodi "% sodium intake from MF",
			(mf_dr1tasug/dr1t_add_sugars)*100 as mf_dr1pctasug "% kcal from added Sugar in MF",
			t3.DR1T_G_REFINED, 
			t3.DR1T_ADD_SUGARS
		FROM NHANES_D1food_mf_1718 t1
			LEFT JOIN NHANESS.DR1TOT_J t2 ON (t1.SEQN = t2.SEQN)
			LEFT JOIN NHANESS.FPED_DR1TOT_1718 t3 ON (t1.SEQN = t3.SEQN)
				WHERE t1.RIDAGEYR >= 2;
QUIT;
/*rows=7129, columns=16*/


/********************************/
/*    NHANES_D2food_mf_1718     */
/********************************/
PROC SQL;
	CREATE TABLE FD AS 
		SELECT t1.SEQN, 
	t1.DR2IFDCD AS FOODCODE, 
	t1.DR2I_G_TOTAL, 
	t1.DR2I_G_WHOLE, 
	t1.DR2I_ADD_SUGARS, 
	t1.WTDR2D,
	t2.DR2IKCAL,
	t2.DR2ICARB,
	t2.DR2ISUGR, 
	t2.DR2IFIBE, 
	t2.DR2ITFAT, 
	t2.DR2ISFAT, 
	t2.DR2ISODI, 
	t2.DR2IGRMS,
	t2.dr2ifdcd,
	t2.DR2_030Z, 
	t2.DR2FS, 
	t2.DR2_040Z
	FROM NHANESS.FPED_DR2IFF_1718 t1
		FULL JOIN NHANESS.DR2IFF_J t2 ON (t1.SEQN = t2.SEQN) AND (t1.dr2iline = t2.dr2iline);
QUIT;
/*rows=93500, columns=18*/

PROC SQL;
   CREATE TABLE NHANES AS 
   SELECT t1.*,
          t2.Portion_weight
      FROM WORK.FD t1
           LEFT JOIN FNDDSA.FNDDS1718_PORTIONWT t2 ON (t1.FOODCODE = t2.FOODCODE)
      ORDER BY t1.SEQN;
QUIT;
  /* Merge in the following variables by foodcode */
Proc import datafile="N:\DIPHRHBB\Nansel - projects\NHANES\Data\Source\2017-2018 FNDDS At A Glance - Foods and Beverages.xlsx" out=FB
	dbms=xlsx replace;
	SHEET="Food and Beverages";
	GETNAMES=NO;
	DATAROW=3;
run;

DATA FB1;
	SET FB (DROP=B C);
	RENAME A=FOODCODE;
	RENAME D=WWEIA_Category_number;
	RENAME E=WWEIA_Category_description;
	LABEL 

		D="WWEIA Category number"
		E="WWEIA Category description"
	;
RUN;

PROC SQL;
	CREATE TABLE NHANES1 AS 
		SELECT t1.*, 
			t2.WWEIA_Category_number "WWEIA Category number", 
			t2.WWEIA_Category_description "WWEIA Category description"

		FROM WORK.NHANES t1
			LEFT JOIN WORK.FB1 t2 ON (t1.FOODCODE = t2.FOODCODE)
				ORDER BY T1.SEQN;
QUIT;
/*rows=93500, columns=21*/

  /*Create variables for moderation food calculation*/
DATA NHANES2;
	SET NHANES1;

	/*sfat_pctkcal*/
	IF DR2IKCAL=0 THEN
		sfat_pctkcal=0;
	ELSE sfat_pctkcal=((DR2ISFAT *9)/ DR2IKCAL)*100;

	/*fat_pctwt*/
	IF DR2IGRMS=0 THEN
		fat_pctwt=0;
	ELSE fat_pctwt=(DR2ITFAT / DR2IGRMS)*100;

	/*asug_pctkcal*/
	IF DR2IKCAL=0 THEN
		asug_pctkcal=0;
	ELSE asug_pctkcal=((DR2I_ADD_SUGARS *16)/ DR2IKCAL)*100;

	/*carbfib_ratio*/
	IF DR2IFIBE=0 THEN
		carbfib_ratio=0;
	ELSE carbfib_ratio=(DR2ICARB/ DR2IFIBE);

	/*whlrefgn_ratio*/
	IF DR2I_G_TOTAL=0 THEN
		whlrefgn_ratio=0;
	ELSE whlrefgn_ratio=DR2I_G_WHOLE/ DR2I_G_TOTAL;
	LABEL
		sfat_pctkcal="Food item % kcal from saturated fat" 
		fat_pctwt="Food item % fat by weight"
		asug_pctkcal="Food item % kcal from added sugar"
		carbfib_ratio="Food item ratio of carbohydrate to fiber"  
		whlrefgn_ratio="Food item proportion of whole grains"
	;
RUN;
/*rows=93500, columns=26*/

/*	Create variables for designating moderation foods*/
DATA NHANES3;
	SET NHANES2;

	/*mf_sodi*/
	IF dr2igrms=0 THEN
		mf_sodi=0;
	ELSE IF (dr2isodi*Portion_weight/dr2igrms) < 460 THEN mf_sodi= 0;
	ELSE IF (dr2isodi*Portion_weight/dr2igrms)>=460 THEN mf_sodi= 1;

	/*mf_refgrn*/
	IF whlrefgn_ratio >0.5 THEN
		mf_refgrn= 0;
	ELSE IF DR2I_G_TOTAL >0.50 AND carbfib_ratio>10 THEN mf_refgrn = 1;
	ELSE mf_refgrn= 0;

	/*mf_asug*/
	IF asug_pctkcal >=20 THEN
		mf_asug=1;
	ELSE IF asug_pctkcal < 20 THEN mf_asug=0;

	/*mf_sfat*/
	IF sfat_pctkcal < 20 THEN
		mf_sfat = 0;
	ELSE IF sfat_pctkcal >= 20 THEN mf_sfat= 1;

	/*mf_tfat*/
	IF fat_pctwt < 9 THEN
		mf_tfat= 0;
	ELSE IF fat_pctwt >= 9 THEN mf_tfat= 1;

	/*mf_score*/
	IF 6402<=WWEIA_CATEGORY_NUMBER<=6806 THEN DO;
		IF MAX(mf_sodi,mf_asug,mf_refgrn,mf_tfat)>0 THEN
			mf_score=1;
		ELSE mf_score=0;
	END;
	ELSE IF 5002<=WWEIA_CATEGORY_NUMBER<=5806 THEN DO;
		IF MAX(mf_sodi,mf_asug,mf_refgrn,mf_tfat,mf_sfat)>0 THEN
			mf_score=1;
		ELSE mf_score=0;
	END;
	ELSE IF MAX(mf_sodi,mf_asug,mf_refgrn,mf_sfat)>0 THEN mf_score=1;
	ELSE mf_score=0;

	IF FOODCODE IN(42102000,42106000,63105010,89902000) THEN
		mf_score= 0;

	IF WWEIA_Category_number IN(7502,7504,7506) then
		mf_score= 1;

	/*mf_fatboth*/
	IF (5002 <= WWEIA_Category_number <= 5806) THEN do;
		IF mf_tfat=1 OR mf_sfat=1 THEN
			mf_fatboth=1;
		ELSE mf_fatboth=0;
	END;

	/*mf_scorecat*/
	IF (6402 <= WWEIA_Category_number <= 6806) THEN
		mf_scorecat= mf_asug + mf_refgrn + mf_sodi + mf_tfat;
	ELSE IF( 5002 <= WWEIA_Category_number <= 5806) THEN mf_scorecat= mf_asug + mf_refgrn + mf_sodi + mf_fatboth;
	ELSE IF WWEIA_Category_number IN (7502,7504,7506) THEN mf_scorecat= 1 + mf_asug + mf_refgrn + mf_sodi + mf_sfat;
	ELSE  mf_scorecat=mf_asug + mf_refgrn + mf_sodi + mf_sfat;

	IF foodcode IN(42102000,42106000,63105010,89902000) then
		mf_scorecat= 0;
	LABEL
		mf_sodi="1 if >= 460 mg sodium per serving, 0 if <460 mg sodium per serving"
		mf_refgrn="1 if  less than 50% whole grain and over 10:1 carb to fiber, 0 if at less 50% whole grain or less than 10:1 carb to fiber "
		mf_asug="1 if more than 20% added sugar,,0 if  less than 20% added sugar"
		mf_sfat="1 if more than 20% saturated fat, 0 if  less than 20% saturated fat"
		mf_tfat="1 if  more than 9% fat by weight, 0 if  less than 9% fat by weight"
		mf_score="1 if  moderation, 0 if  not moderation"
		mf_fatboth="1 if total or saturated fat exceeds cutpoint, 0 if not"
		mf_scorecat="Number of moderation foods criteria met"
	;
RUN;
/*rows=93500, columns=34*/

/*Create collapsed variables by summing across all observations for each SEQN, representing total energy per person of moderation foods */
/*calculate variables indicating the quantity of moderation foods consumed.*/
proc sql;
create table NHANES_D2food_mf_1718 as
select 
    *,
	sum(case when mf_score =1  then dr2ikcal else 0 end) as mf_dr2tkcal "total kcal from moderation foods",
    sum(case when mf_score =1  then dr2isodi else 0 end) as mf_dr2tsodi "Total sodium intake from moderation foods",
    sum(case when mf_score =1  then dr2i_add_sugars else 0 end) as mf_dr2tasug "Total grams added Sugar in MF",
    sum(mf_score) as mf_dr2tfoods "Total number of moderation foods per person"
from NHANES3
group by seqn;
quit;
/*rows=93500, columns=38*/
/***********************************/
/*   NHANES_D2food_mf_1718_total   */
/***********************************/

PROC SQL;
	CREATE TABLE NHANES_D2food_mf_1718_total  AS 
		SELECT DISTINCT t1.SEQN, 
			t1.mf_dr2tkcal, 
			t1.mf_dr2tsodi, 
			t1.mf_dr2tasug, 
			t1.mf_dr2tfoods, 
			t2.dr2TKCAL, 
			t2.dr2TSODI, 
			t2.dr2TSUGR, 
			t2.dr2TFIBE, 
			t2.dr2TTFAT, 
			t2.dr2TSFAT,
			(mf_dr2tkcal/dr2tkcal)*100 as mf_dr2pctkcal "% kcal from MF",
			(mf_dr2tsodi/ dr2tsodi)*100 as mf_dr2pctsodi "% sodium intake from MF",
			(mf_dr2tasug/dr2t_add_sugars)*100 as mf_dr2pctasug "% kcal from added Sugar in MF",
			t3.DR2T_G_REFINED, 
			t3.DR2T_ADD_SUGARS
		FROM NHANES_D2food_mf_1718 t1
			LEFT JOIN NHANESS.DR2TOT_J t2 ON (t1.SEQN = t2.SEQN)
			LEFT JOIN NHANESS.FPED_DR2TOT_1718 t3 ON (t1.SEQN = t3.SEQN)
			LEFT JOIN NHANESS.DEMO_J t4 ON (t1.SEQN = t4.SEQN)
				WHERE t4.RIDAGEYR >= 2
					ORDER BY T1.SEQN;
QUIT;
/*rows=6184, columns=16*/

/******************************************************/
/*               NHANES_mf_both                       */
/******************************************************/

/*Merge the following variables 1:1 by SEQN into NHANES_mf_both */
PROC SQL;
	CREATE TABLE NHANES_MF_1718_BOTH  AS 
		SELECT COALESCE(t1.SEQN, t2.SEQN)AS SEQN "Respondent sequence number",
		    t1.mf_dr1tkcal, 
			t1.mf_dr1tsodi, 
			t1.mf_dr1tasug, 
			t1.mf_dr1tfoods, 
			t1.DR1TKCAL, 
			t1.DR1TSODI, 
			t1.DR1T_ADD_SUGARS,	
			t2.mf_dr2tkcal, 
			t2.mf_dr2tsodi, 
			t2.mf_dr2tasug, 
			t2.mf_dr2tfoods, 
			t2.DR2TKCAL, 
			t2.DR2TSODI, 
			t2.DR2T_ADD_SUGARS,
			((mf_dr1tkcal + mf_dr2tkcal)/ (dr1tkcal+ dr2tkcal))*100  as mf_totalpct "Total percent kcal from moderation foods across both days",
			((mf_dr1tasug + mf_dr2tasug)/ (dr1t_add_sugars+ dr2t_add_sugars)) *100  as mf_totaladdsug "Total percent added sugar from moderation foods across both days",
			((mf_dr1tsodi + mf_dr2tsodi)/ (dr1tsodi+ dr2tsodi))*100  as mf_totalsodi "Total percent sodium from moderation foods across both days",
			mf_dr1tfoods + mf_dr2tfoods  as mf_totalfoods "Total number of moderation foods across both days"

		FROM NHANES_D1FOOD_MF_1718_TOTAL t1
			INNER JOIN NHANES_D2FOOD_MF_1718_TOTAL t2 ON (t1.SEQN = t2.SEQN);
QUIT;
/*rows=6183, columns=19*/
