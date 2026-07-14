/* Moderation Food Classification Method — Day-1 food-item classification logic.
   The DATA NHANES2 / DATA NHANES3 steps below are lifted verbatim from
   ForPublish_1718_ACD.sas. Upstream, WORK.NHANES1 is built by joining the
   internal NHANES / FPED / FNDDS libraries and PROC IMPORTing an internal
   N:\ workbook; here it is a small inline stand-in with the same food-item
   column shape, so the derived-variable and moderation-food threshold logic
   can be exercised in isolation. */

/* Mock stand-in for the joined WORK.NHANES1 dataset. Rows chosen to exercise
   each moderation-food threshold branch and the special-case foodcode/category
   overrides in DATA NHANES3. */
DATA NHANES1;
    INFILE DATALINES DSD TRUNCOVER;
    INPUT SEQN FOODCODE DR1I_G_TOTAL DR1I_G_WHOLE DR1I_ADD_SUGARS
          DR1IKCAL DR1ICARB DR1IFIBE DR1ITFAT DR1ISFAT DR1ISODI
          DR1IGRMS Portion_weight WWEIA_Category_number;
    LABEL WWEIA_Category_number="WWEIA Category number";
    DATALINES;
93701,11111000,1.0,0.9,0.2,150,20,3,4,1,120,200,240,1602
93701,53105000,2.0,0.1,6.0,300,45,1,12,7,650,150,60,5502
93702,57000000,1.5,0.2,3.0,220,40,1,6,3,500,90,120,6404
93702,42102000,0.5,0.0,0.5,90,10,0.5,8,2,300,50,55,4002
93703,75001000,0.0,0.0,0.0,25,5,2,0.2,0.0,15,100,150,7502
93703,63105010,0.8,0.1,1.0,110,22,4,3,1,80,130,100,4002
93704,58106210,0.0,0.0,8.0,400,60,0.2,18,9,900,120,80,5804
93704,91703130,0.0,0.0,10.0,180,45,0.0,0.0,0.0,5,60,45,7002
;
RUN;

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

/* Show the per-food-item classification results. */
PROC PRINT DATA=NHANES3 LABEL;
	VAR FOODCODE WWEIA_Category_number mf_sodi mf_refgrn mf_asug mf_sfat mf_tfat mf_score mf_scorecat;
RUN;

/* Distribution of moderation-food scores across the sample. */
PROC FREQ DATA=NHANES3;
	TABLES mf_score mf_scorecat;
RUN;
