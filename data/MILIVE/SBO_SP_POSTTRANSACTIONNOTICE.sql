CREATE PROCEDURE SBO_SP_PostTransactionNotice
(
	in object_type nvarchar(30), 				-- SBO Object Type
	in transaction_type nchar(1),			-- [A]dd, [U]pdate, [D]elete, [C]ancel, C[L]ose
	in num_of_cols_in_key int,
	in list_of_key_cols_tab_del nvarchar(255),
	in list_of_cols_val_tab_del nvarchar(255)
)
LANGUAGE SQLSCRIPT
AS
-- Return values
error  int;				-- Result (0 for no error)
error_message nvarchar (200); 		-- Error string to be displayed
------For MobiAlert
DocEntry int;
MailID nvarchar(200);
Mobile nvarchar(200);
EmailCC nvarchar(300);
EmailBCC nvarchar(200);
ObjectType nvarchar(200);
Mobi_TYPE nvarchar(200);
DBName nvarchar(200);
TEMPQC int;
TEMPRND int;
TEMP int;

begin

error := 0;
error_message := N'Ok';

---------------------Delivery--Mobi Alert---------09-12-2024----------By VC Team--------------------------------------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

    SELECT COUNT(*) INTO TEMP FROM
    (
        SELECT T1."CardCode", MIN(T0."DueDate") AS "DueDateOld", T1."Balance", T1."CreditLine"
        FROM JDT1 T0
        INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" AND T1."CardType" = 'C' AND T1."CardCode" LIKE 'CPE%'
        WHERE T0."BalDueDeb" != T0."BalDueCred" AND T1."CardCode" =
        (SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15)
        GROUP BY T1."CardCode", T1."Balance", T1."CreditLine"
    ) AS A
    WHERE DAYS_BETWEEN(A."DueDateOld", CURRENT_DATE) <= 0
      AND (
          SELECT T1."Balance" FROM ODRF T0
          LEFT OUTER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      ) >=
      (
          SELECT T1."CreditLine" FROM ODRF T0
          LEFT JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      )
      AND (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15) NOT IN (5, 70, 34, 23, 73);

    IF :TEMP > 0 THEN
        SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        MailID := 'cfo@matangiindustries.com';
        Mobile := '';

        -- Dynamically add Salesmgr to CC only if OSLP."Email" matches the list
        SELECT 'saleshead@matangiindustries.com,' ||
               CASE WHEN SUM(CASE WHEN T2."Email" IN ('amsales2@matangiindustries.com','bde6@matangiindustries.com','sales5@matangiindustries.com', 'sales1@matangiindustries.com','sales7@matangiindustries.com') THEN 1 ELSE 0 END) > 0
               THEN 'Salesmgr@matangiindustries.com,' ELSE '' END ||
               'Ramesh@matangiindustries.com,custsupport@matangiindustries.com' INTO EmailCC
        FROM ODRF T0
        INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
        INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
        WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        EmailBCC := '';
        ObjectType := 'A';
        Mobi_TYPE := 'Delivery Credit Limit Passed';
        SELECT CURRENT_SCHEMA INTO DBName FROM Dummy;

        IF(:DBName = 'MILIVE') THEN
            CALL "MOBIALERT"."Add_Config_Proc" (115, :DocEntry, :transaction_type, :MailID, :Mobile, :EmailCC, :EmailBCC, :ObjectType, :Mobi_TYPE);
        END IF;
    END IF;
END IF;

---------------------Delivery--Mobi Alert---------16-12-2024------02 SalesDel Crd Lmt 0 and OD Days 0 to 15>>SM---------------------------------------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

    SELECT COUNT(*) INTO TEMP FROM
    (
        SELECT T1."CardCode", MIN(T0."DueDate") AS "DueDateOld", T1."Balance", T1."CreditLine"
        FROM JDT1 T0
        INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" AND T1."CardType" = 'C' AND T1."CardCode" LIKE 'CPE%'
        WHERE T0."BalDueDeb" != T0."BalDueCred" AND T1."Balance" > 0 AND T1."CardCode" =
        (SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15)
        GROUP BY T1."CardCode", T1."Balance", T1."CreditLine"
    ) AS A
    WHERE DAYS_BETWEEN(A."DueDateOld", CURRENT_DATE) > 0 AND DAYS_BETWEEN(A."DueDateOld", CURRENT_DATE) <= 15
      AND (
          SELECT T1."Balance" FROM ODRF T0
          LEFT JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      ) <=
      (
          SELECT T1."CreditLine" FROM ODRF T0
          LEFT JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      )
      AND (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15) NOT IN (5, 70, 34, 23, 73);

    IF :TEMP > 0 THEN
        SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        -- Dynamically check the Sales Employee email and conditionally add Salesmgr
        SELECT CASE
            WHEN SUM(CASE WHEN T2."Email" IN ('bde4@matangiindustries.com', 'sales4@matangiindustries.com') THEN 1 ELSE 0 END) > 0 THEN 'saleshead@matangiindustries.com,custsupport@matangiindustries.com'
            WHEN SUM(CASE WHEN T2."Email" IN ('amsales2@matangiindustries.com','bde6@matangiindustries.com','sales5@matangiindustries.com','sales1@matangiindustries.com','sales7@matangiindustries.com') THEN 1 ELSE 0 END) > 0 THEN 'Salesmgr@matangiindustries.com,custsupport@matangiindustries.com'
            ELSE 'saleshead@matangiindustries.com,custsupport@matangiindustries.com'
        END INTO MailID
        FROM ODRF T0
        INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
        INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
        WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        Mobile := '';
        EmailCC := 'Ramesh@matangiindustries.com';
        EmailBCC := '';
        ObjectType := 'B';
        Mobi_TYPE := 'Delivery - Credit Limit Passed2';

        SELECT CURRENT_SCHEMA INTO DBName FROM Dummy;

        IF(:DBName = 'MILIVE') THEN
            CALL "MOBIALERT"."Add_Config_Proc" (115, :DocEntry, :transaction_type, :MailID, :Mobile, :EmailCC, :EmailBCC, :ObjectType, :Mobi_TYPE);
        END IF;
    END IF;
END IF;

---------------------Delivery--Mobi Alert---------16-12-2024------03 SalesDel Crd Lmt Cross and OD Days 0 to 15 -->CFO-----------------------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

    SELECT COUNT(*) INTO TEMP FROM
    (
        SELECT T1."CardCode", MIN(T0."DueDate") AS "DueDateOld", T1."Balance", T1."CreditLine"
        FROM JDT1 T0
        INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" AND T1."CardType" = 'C' AND T1."CardCode" LIKE 'CPE%'
        WHERE T0."BalDueDeb" != T0."BalDueCred" AND T1."Balance" > 0 AND T1."CardCode" =
        (SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15)
        GROUP BY T1."CardCode", T1."Balance", T1."CreditLine"
    ) AS A
    WHERE DAYS_BETWEEN(A."DueDateOld", CURRENT_DATE) > 0 AND DAYS_BETWEEN(A."DueDateOld", CURRENT_DATE) <= 15
      AND (
          SELECT T1."Balance" FROM ODRF T0
          LEFT JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T1."Balance" > 0 AND T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      ) >=
      (
          SELECT T1."CreditLine" FROM ODRF T0
          LEFT JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      )
      AND (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15) NOT IN (5, 70, 34, 23, 73);

    IF :TEMP > 0 THEN
        SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        MailID := 'cfo@matangiindustries.com';
        Mobile := '';

        -- Dynamically add Salesmgr to CC only if OSLP."Email" matches the list
        SELECT 'Ramesh@matangiindustries.com,saleshead@matangiindustries.com,' ||
               CASE WHEN SUM(CASE WHEN T2."Email" IN ('amsales2@matangiindustries.com','bde6@matangiindustries.com','sales5@matangiindustries.com', 'sales1@matangiindustries.com','sales7@matangiindustries.com') THEN 1 ELSE 0 END) > 0
               THEN 'Salesmgr@matangiindustries.com,' ELSE '' END ||
               'custsupport@matangiindustries.com' INTO EmailCC
        FROM ODRF T0
        INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
        INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
        WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        EmailBCC := '';
        ObjectType := 'D';
        Mobi_TYPE := 'Delivery - Credit Limit Passed3';
        SELECT CURRENT_SCHEMA INTO DBName FROM Dummy;

        IF(:DBName = 'MILIVE') THEN
            CALL "MOBIALERT"."Add_Config_Proc" (115, :DocEntry, :transaction_type, :MailID, :Mobile, :EmailCC, :EmailBCC, :ObjectType, :Mobi_TYPE);
        END IF;
    END IF;
END IF;

---------------------Delivery--Mobi Alert---------16-12-2024------04 SalesDel Crd Lmt 0 and OD Days > 15 -->SM+CFO--------------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

    SELECT COUNT(*) INTO TEMP FROM
    (
        SELECT T1."CardCode", MIN(T0."DueDate") AS "DueDateOld", T1."Balance", T1."CreditLine"
        FROM JDT1 T0
        INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" AND T1."CardType" = 'C' AND T1."CardCode" LIKE 'CPE%'
        WHERE T0."BalDueDeb" != T0."BalDueCred" AND T1."CardCode" =
        (SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15)
        GROUP BY T1."CardCode", T1."Balance", T1."CreditLine"
    ) AS A
    WHERE DAYS_BETWEEN(A."DueDateOld", CURRENT_DATE) > 15
      AND (
          SELECT T1."Balance" FROM ODRF T0
          LEFT OUTER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T1."Balance" > 0 AND T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      ) <=
      (
          SELECT T1."CreditLine" FROM ODRF T0
          LEFT JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      )
      AND (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15) NOT IN (5, 70, 34, 23, 73);

    IF :TEMP > 0 THEN
        SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        MailID := 'cfo@matangiindustries.com';
        Mobile := '';

        -- Dynamically add Salesmgr to CC only if OSLP."Email" matches the list
        SELECT 'Ramesh@matangiindustries.com,saleshead@matangiindustries.com,' ||
               CASE WHEN SUM(CASE WHEN T2."Email" IN ('amsales2@matangiindustries.com','bde6@matangiindustries.com','sales5@matangiindustries.com', 'sales1@matangiindustries.com','sales7@matangiindustries.com') THEN 1 ELSE 0 END) > 0
               THEN 'Salesmgr@matangiindustries.com,' ELSE '' END ||
               'custsupport@matangiindustries.com' INTO EmailCC
        FROM ODRF T0
        INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
        INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
        WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        EmailBCC := '';
        ObjectType := 'E';
        Mobi_TYPE := 'Delivery - Credit Limit Passed4';
        SELECT CURRENT_SCHEMA INTO DBName FROM Dummy;

        IF(:DBName = 'MILIVE') THEN
            CALL "MOBIALERT"."Add_Config_Proc" (115, :DocEntry, :transaction_type, :MailID, :Mobile, :EmailCC, :EmailBCC, :ObjectType, :Mobi_TYPE);
        END IF;
    END IF;
END IF;

---------------------Delivery--Mobi Alert---------16-12-2024------05 SalesDel Crd Lmt > 0 and OD Days > 15 -->SM+CFO---------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

    SELECT COUNT(*) INTO TEMP FROM
    (
        SELECT T1."CardCode", MIN(T0."DueDate") AS "DueDateOld", T1."Balance", T1."CreditLine"
        FROM JDT1 T0
        INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" AND T1."CardType" = 'C' AND T1."CardCode" LIKE 'CPE%'
        WHERE T0."BalDueDeb" != T0."BalDueCred" AND T1."CardCode" =
        (SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15)
        GROUP BY T1."CardCode", T1."Balance", T1."CreditLine"
    ) AS A
    WHERE DAYS_BETWEEN(A."DueDateOld", CURRENT_DATE) > 15
      AND (
          SELECT T1."Balance" FROM ODRF T0
          LEFT OUTER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T1."Balance" > 0 AND T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      ) >=
      (
          SELECT T1."CreditLine" FROM ODRF T0
          LEFT JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
          WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15
      )
      AND (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15) NOT IN (5, 70, 34, 23, 73);

    IF :TEMP > 0 THEN
        SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        MailID := 'cfo@matangiindustries.com';
        Mobile := '';

        -- Dynamically add Salesmgr to CC only if OSLP."Email" matches the list
        SELECT 'Ramesh@matangiindustries.com,saleshead@matangiindustries.com,' ||
               CASE WHEN SUM(CASE WHEN T2."Email" IN ('amsales2@matangiindustries.com','bde6@matangiindustries.com','sales5@matangiindustries.com', 'sales1@matangiindustries.com','sales7@matangiindustries.com') THEN 1 ELSE 0 END) > 0
               THEN 'Salesmgr@matangiindustries.com,' ELSE '' END ||
               'custsupport@matangiindustries.com' INTO EmailCC
        FROM ODRF T0
        INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
        INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
        WHERE T0."DocEntry" = :list_of_cols_val_tab_del AND T0."ObjType" = 15;

        EmailBCC := '';
        ObjectType := 'F';
        Mobi_TYPE := 'Delivery - Credit Limit Passed5';
        SELECT CURRENT_SCHEMA INTO DBName FROM Dummy;

        IF(:DBName = 'MILIVE') THEN
            CALL "MOBIALERT"."Add_Config_Proc" (115, :DocEntry, :transaction_type, :MailID, :Mobile, :EmailCC, :EmailBCC, :ObjectType, :Mobi_TYPE);
        END IF;
    END IF;
END IF;

---------------------AR Invoice--Mobi Alert---------16-12-2024------06 SalesInv Crd Lmt < 0 and OD Days > 10 -->CFO---------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

	select Count(*) into TEMP from
	(select T1."CardCode",min(T0."DueDate") as "DueDateOld",T1."Balance",T1."CreditLine" from JDT1 T0
		INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" and T1."CardType"='C' and T1."CardCode" LIKE 'CPD%'
		where T0."BalDueDeb" != T0."BalDueCred" and T1."Balance">0 and T1."CardCode" =
		(SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
		group by T1."CardCode",T1."Balance",T1."CreditLine" ) as A where DAYS_BETWEEN(A."DueDateOld",Current_Date)<0 and
			(SELECT T1."Balance" FROM ODRF T0
			left outer join OCRD T1 on T0."CardCode" = T1."CardCode"
			WHERE T1."Balance">0 and T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
			>=
			(SELECT T1."CreditLine" FROM ODRF T0
			Left Join OCRD T1 on T0."CardCode" = T1."CardCode"
			WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
			and (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13) NOT IN (5,70,34,23,73);

	IF :TEMP > 0 THEN

		SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13;
		MailID := 'cfo@matangiindustries.com';
		Mobile := '';
		EmailCC := 'ramesh@matangiindustries.com,amsales1@matangiindustries.com,custsupport@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'K';
		Mobi_TYPE := 'Invoice - Credit Limit Passed06';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (113,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	END IF;
END IF;

---------------------AR Invoice--Mobi Alert---------16-12-2024------07 SalesInv Crd Lmt 0 and OD Days 0 to 10>>SM---------------------------------------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

	select Count(*) into TEMP from
	(select T1."CardCode",min(T0."DueDate") as "DueDateOld",T1."Balance",T1."CreditLine" from JDT1 T0
		INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" and T1."CardType"='C' and T1."CardCode" LIKE 'CPD%'
		where T0."BalDueDeb" != T0."BalDueCred" and T1."Balance">0 and T1."CardCode" =
		(SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
		group by T1."CardCode",T1."Balance",T1."CreditLine" ) as A where DAYS_BETWEEN(A."DueDateOld",Current_Date)>0 and DAYS_BETWEEN(A."DueDateOld",Current_Date)<=10 and
			(SELECT T1."Balance" FROM ODRF T0
			left outer join OCRD T1 on T0."CardCode" = T1."CardCode"
			WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
			<=
			(SELECT T1."CreditLine" FROM ODRF T0
			Left Join OCRD T1 on T0."CardCode" = T1."CardCode"
			WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
			and (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13) NOT IN (5,70,34,23,73);

	IF :TEMP > 0 THEN

		SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13;

		MailID := 'amsales1@matangiindustries.com,custsupport@matangiindustries.com';
		Mobile := '';
		EmailCC := 'ramesh@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'H';
		Mobi_TYPE := 'Invoice - Credit Limit Passed07';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (113,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	END IF;
END IF;
---------------------AR Invoice--Mobi Alert---------16-12-2024------08 SalesInv Crd Lmt Cross and OD Days 0 to 10 -->CFO-----------------------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

	select Count(*) into TEMP from
	(select T1."CardCode",min(T0."DueDate") as "DueDateOld",T1."Balance",T1."CreditLine" from JDT1 T0
		INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" and T1."CardType"='C' and T1."CardCode" LIKE 'CPD%'
		where T0."BalDueDeb" != T0."BalDueCred" and T1."Balance">0 and T1."CardCode" =
		(SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
		group by T1."CardCode",T1."Balance",T1."CreditLine" ) as A where DAYS_BETWEEN(A."DueDateOld",Current_Date)>0 and DAYS_BETWEEN(A."DueDateOld",Current_Date)<=10 and
			(SELECT T1."Balance" FROM ODRF T0
			left outer join OCRD T1 on T0."CardCode" = T1."CardCode"
			WHERE T1."Balance">0 and T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
			>=
			(SELECT T1."CreditLine" FROM ODRF T0
			Left Join OCRD T1 on T0."CardCode" = T1."CardCode"
			WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
			and (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13) NOT IN (5,70,34,23,73);

	IF :TEMP > 0 THEN

		SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13;

		MailID := 'cfo@matangiindustries.com';
		Mobile := '';
		EmailCC := 'ramesh@matangiindustries.com,amsales1@matangiindustries.com,custsupport@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'I';
		Mobi_TYPE := 'Invoice - Credit Limit Passed08';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (113,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	END IF;
END IF;

---------------By VC Team------Invoice--Mobi Alert---------12-12-2024-------09 SalesInv Crd Lmt 0 and OD Days > 10 -->SM+CFO--------------------------

IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN


	select Count(*) into TEMP  from
(select T0."ShortName",T1."Balance", T1."CreditLine",Min(T0."DueDate") as "MinDueDate" from JDT1 T0
INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" and T1."CardType"='C' and  T1."CardCode" LIKE 'CPD%'
where  T0."BalDueDeb" != T0."BalDueCred" and T1."Balance">0 and T0."TransType" <> 30
group by T0."ShortName",T1."Balance", T1."CreditLine") as A
where  Days_Between(A."MinDueDate",Current_Date)>10
	and
	(SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" = 13) NOT IN (5,70,34,23,73)
	and
	(SELECT T1."Balance" FROM ODRF T0
	Left Join OCRD T1 on T0."CardCode" = T1."CardCode"
	WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" = 13)
	<=
	(SELECT T1."CreditLine" FROM ODRF T0
	Left Join OCRD T1 on T0."CardCode" = T1."CardCode"
	WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" = 13)
	and
	A."ShortName" = (SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" = 13);

	IF :TEMP > 0 THEN

		SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" = 13;

		MailID := 'cfo@matangiindustries.com,amsales1@matangiindustries.com,custsupport@matangiindustries.com';
		Mobile := '';
		EmailCC := 'Ramesh@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'C';
		Mobi_TYPE := 'Invoice Credit Limit Passed';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (113,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	END IF;
END IF;
---------------------AR Invoice--Mobi Alert---------16-12-2024------10 SalesInv Crd Lmt > 0 and OD Days > 10 -->SM+CFO--------------------
IF (:object_type = '112' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

	select Count(*) into TEMP from
	(select T1."CardCode",min(T0."DueDate") as "DueDateOld",T1."Balance",T1."CreditLine" from JDT1 T0
		INNER JOIN OCRD T1 ON T0."ShortName" = T1."CardCode" and T1."CardType"='C' and T1."CardCode" LIKE 'CPD%'
		where T0."BalDueDeb" != T0."BalDueCred" and T1."Balance">0 and T1."CardCode" =
		(SELECT T0."CardCode" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
		group by T1."CardCode",T1."Balance",T1."CreditLine" ) as A where DAYS_BETWEEN(A."DueDateOld",Current_Date)>10 and
			(SELECT T1."Balance" FROM ODRF T0
			Left Join OCRD T1 on T0."CardCode" = T1."CardCode"
			WHERE T1."Balance">0 and T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
			>=
			(SELECT T1."CreditLine" FROM ODRF T0
			Left Join OCRD T1 on T0."CardCode" = T1."CardCode"
			WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13)
			and (SELECT T0."GroupNum" FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13) 	NOT IN (5,70,34,23,73);

	IF :TEMP > 0 THEN

		SELECT T0."DocEntry" INTO DocEntry FROM ODRF T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del and T0."ObjType" =13;

		MailID := 'cfo@matangiindustries.com';
		Mobile := '';
		EmailCC := 'ramesh@matangiindustries.com,amsales1@matangiindustries.com,custsupport@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'J';
		Mobi_TYPE := 'Invoice - Credit Limit Passed10';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (113,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	END IF;
END IF;

---Purchase Request to PO Generate Alert for Unit-I----
IF (:object_type = '22' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and T1."BaseType"='1470000113' and T2."ItmsGrpCod" in ('109','110','111','112','114','115','117','119') and T0."BPLId"='3' and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID:= 'eni@matangiindustries.com,project1@matangiindustries.com';
		Mobile := '';
		EmailCC := 'devarsh@matangiindustries.com,unithead1@matangiindustries.com,purchasemgr@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'P';
		Mobi_TYPE := 'Po Generated U1';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

---Purchase Request to PO Generate Alert for Unit-II----
IF (:object_type = '22' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and T1."BaseType"='1470000113' and T2."ItmsGrpCod" in ('109','110','111','112','114','115','117','119') and T0."BPLId"='4' and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID:= 'eni@matangiindustries.com,project1@matangiindustries.com';
		Mobile := '';
		EmailCC := 'ramesh@matangiindustries.com,unithead2@matangiindustries.com,purchasemgr@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'O';
		Mobi_TYPE := 'Po Generated U2';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
---Sales Order Export remarks alert to Export team----
IF (:object_type = '17' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

    SELECT count(*) INTO Temp FROM ORDR T0
    WHERE T0."CANCELED"='N' AND (T0."CardCode" LIKE 'CPE%' OR T0."CardCode" LIKE 'COE%' OR T0."CardCode" LIKE 'CIE%')
      AND CAST(T0."U_ExportRemarks" AS Nvarchar)='Yes' AND T0."DocEntry"=:list_of_cols_val_tab_del;

    IF :Temp > 0 THEN

        SELECT T0."DocEntry" INTO DocEntry FROM ORDR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

        MailID := 'exports@matangiindustries.com,impex@matangiindustries.com,export.doc@matangiindustries.com';
        Mobile := '';

        -- Dynamically add salesmgr to CC only if OSLP."Email" matches the list
        SELECT 'mgrppc@matangiindustries.com,amexport@matangiindustries.com,saleshead@matangiindustries.com,' ||
               CASE WHEN SUM(CASE WHEN T2."Email" IN ('amsales2@matangiindustries.com','bde6@matangiindustries.com','sales5@matangiindustries.com') THEN 1 ELSE 0 END) > 0
               THEN 'salesmgr@matangiindustries.com,' ELSE '' END ||
               'custsupport@matangiindustries.com' INTO EmailCC
        FROM ORDR T0
        INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
        INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
        WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

        EmailBCC := '';
        ObjectType := 'S';
        Mobi_TYPE := 'Sales Order Export Remarks Alert';

        SELECT CURRENT_SCHEMA INTO DBName FROM Dummy;

        IF(:DBName = 'MILIVE') THEN
            CALL "MOBIALERT"."Add_Config_Proc" (117,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
        END IF;
    END IF;
END IF;

---Outgoing Payment Advice for RM/PM----
IF (:object_type = '46' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

select count(*) into Temp from OVPM where Left("CardCode",4) in ('VIRD','VIRI','VPRD','VPRI','VPPD') and "DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OVPM T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		select STRING_AGG("E_MailL",',') INTO MailID from
		(
			select Distinct T1."E_MailL" FROM OCRD T0
			Inner Join OCPR T1 on T0."CardCode"=T1."CardCode"
			Inner Join OVPM T2 on T0."CardCode"=T2."CardCode"
			where  T0."CardType"='S' and T2."Canceled"='N' and Left(T0."CardCode",4) in ('VIRD','VIRI','VPRD','VPRI','VPPD') and T2."DocEntry"=:list_of_cols_val_tab_del
		) P;
		Mobile := '';
		EmailCC := 'purchasemgr1@matangiindustries.com';
		EmailBCC := 'accounts2@matangiindustries.com,accounts8@matangiindustries.com';
		ObjectType := 'R';
		Mobi_TYPE := 'Outgoing Payment Advice';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (146,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

---Outgoing Payment Advice for Engineering----
IF (:object_type = '46' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

select count(*) into Temp from OVPM where Left("CardCode",4) in ('VEXP','VFAS','VGPR','VLAB') and "DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OVPM T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		select STRING_AGG("E_MailL",',') INTO MailID from
		(
			select Distinct T1."E_MailL" FROM OCRD T0
			Inner Join OCPR T1 on T0."CardCode"=T1."CardCode"
			Inner Join OVPM T2 on T0."CardCode"=T2."CardCode"
			where  T0."CardType"='S' and T2."Canceled"='N' and Left(T0."CardCode",4) in ('VEXP','VFAS','VGPR','VLAB') and T2."DocEntry"=:list_of_cols_val_tab_del
		) P;
		Mobile := '';
		EmailCC := 'purchasemgr@matangiindustries.com';
		EmailBCC := 'accounts2@matangiindustries.com,accounts8@matangiindustries.com';
		ObjectType := 'E';
		Mobi_TYPE := 'Outgoing Payment Advice Engg MLLP';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (146,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

IF (:object_type = 'SHIPMASTER' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

    SELECT COUNT(*) INTO TEMP
    FROM "@SHIPMASTER"
    WHERE IFNULL("U_Scheme1", '') <> ''
      AND IFNULL("U_BLDate", '') = ''
      AND "Code" = :list_of_cols_val_tab_del;

    IF :TEMP > 0 THEN
        SELECT T0."Code" INTO DocEntry FROM "@SHIPMASTER" T0 WHERE T0."Code" = :list_of_cols_val_tab_del;

        -- Efficiently construct the MailID string
        SELECT
            'saleshead@matangiindustries.com,custsupport@matangiindustries.com'
            -- 1. Conditionally add the Sales Manager
            || CASE
                WHEN SUM(CASE WHEN T1."Email" IN ('amsales2@matangiindustries.com','bde6@matangiindustries.com','sales5@matangiindustries.com') THEN 1 ELSE 0 END) > 0
                THEN ',salesmgr@matangiindustries.com'
                ELSE ''
               END
            -- 2. Conditionally add the Sales Employee email(s)
            || CASE
                WHEN COUNT(T1."Email") > 0
                THEN ',' || STRING_AGG(T1."Email", ',')
                ELSE ''
               END
        INTO MailID
        FROM "@SHIPMASTER" S0
        JOIN OCRD T0 ON S0."U_BPCode" = T0."CardCode"
        LEFT JOIN OSLP T1 ON T0."SlpCode" = T1."SlpCode"
        WHERE T0."CardType" = 'C' AND S0."Code" = :list_of_cols_val_tab_del;

        Mobile := '';
        EmailCC := 'mgrppc@matangiindustries.com,amexport@matangiindustries.com,export.doc@matangiindustries.com,impex@matangiindustries.com,exports@matangiindustries.com,export.logistic@matangiindustries.com,sales1@matangiindustries.com,sales7@matangiindustries.com';
        EmailBCC := 'sap2@matangiindustries.com,sap@matangiindustries.com';
        ObjectType := 'D';
        Mobi_TYPE := 'Vessel/Voyage Data';

        SELECT CURRENT_SCHEMA INTO DBName FROM Dummy;

        IF(:DBName = 'MILIVE') THEN
            CALL "MOBIALERT"."Add_Config_Proc" (333, :DocEntry, :transaction_type, :MailID, :Mobile, :EmailCC, :EmailBCC, :ObjectType, :Mobi_TYPE);
        END IF;
    END IF;
END IF;

---Sales Order Generate alert to Business Head(SC,DI,OF)----
/*IF (:object_type = '17' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

select count(*) into Temp from ORDR T0
where T0."CANCELED"='N'
and (T0."CardCode" like 'CSE%' or T0."CardCode" like 'COE%' or T0."CardCode" like 'CIE%'  or T0."CardCode" like 'CID%' or T0."CardCode" like 'COD%' or T0."CardCode" like 'CSD%')
and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM ORDR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID:= 'devarsh@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := '';
		ObjectType := 'R';
		Mobi_TYPE := 'Sales Order ';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (117,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;*/
----------------------------- PR of RM is generated --------------------------------------------
IF (:object_type = '1470000113' AND (:transaction_type = 'A')) THEN

	select count(T0."DocEntry") INTO Temp from OPRQ T0 JOIN PRQ1 T1 ON T0."DocEntry" = T1."DocEntry" JOIN OUSR T3 ON T3."USERID" = T0."UserSign"
	WHERE (T1."ItemCode" LIKE 'PC%' OR T1."ItemCode" LIKE 'OF%' OR T1."ItemCode" LIKE 'DI%') AND T3."USER_CODE" IN ('prod07') and T0."DocEntry"=:list_of_cols_val_tab_del;

	If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPRQ T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		MailID = 'purchasemgr1@matangiindustries.com,purchase@matangiindustries.com,sanjay@matangiindustries.com,deepak@matangiindustries.com,purchase4@matangiindustries.com,purchasemgr1@matangiindustries.com';
		Mobile := '';
		EmailCC := 'mgrppc@matangiindustries.com,ea1@matangiindustries.com,exppc@matangiindustries.com,plant@matangiindustries.com,ogops@minalspecialities.com';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com,sap1@matangiindustries.com';
		ObjectType := 'P';
		Mobi_TYPE := 'RM PR Generated - MILIVE';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (334,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
----------------------------- Customer Complain Generated --------------------------------------------
IF (:object_type = '191' AND (:transaction_type = 'A' /*or :transaction_type = 'U'*/)) THEN

	select count(T0."callID") INTO Temp from OSCL T0 WHERE T0."callID"=:list_of_cols_val_tab_del;

	SELECT STRING_AGG("Email", ',') INTO EmailCC FROM

		(SELECT T2."Email" AS "Email" FROM OSCL T0
		JOIN OCRD T1 ON T0."customer" = T1."CardCode"
	    JOIN OSLP T2 ON T2."SlpCode" = T1."SlpCode"
	    WHERE T0."callID"=:list_of_cols_val_tab_del

	    UNION ALL

	    SELECT 'saleshead@matangiindustries.com,salesmgr@matangiindustries.com,custsupport@matangiindustries.com' from dummy) E;


	If :Temp > 0 then

		SELECT T0."callID" INTO DocEntry FROM OSCL T0 WHERE T0."callID"=:list_of_cols_val_tab_del;

		MailID = 'qaqcmgr@matangiindustries.com,qa@matangiindustries.com';
		Mobile := '';
		EmailCC := 'unithead1@matangiindustries.com,unithead2@matangiindustries.com,productionmgr2@matangiindustries.com,mgrproductionpc2@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'C';
		Mobi_TYPE := 'Customer Complain';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (191,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
--------------------------------------------------------------------------------------------------------------------------------
--- Direct Purchase Order Generated : PC,SC/DI,OF ----
IF (:object_type = '22' AND (:transaction_type = 'A')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and (T1."ItemCode" like 'PC%' OR T1."ItemCode" like 'DI%' OR T1."ItemCode" like 'OF%') AND T1."BaseType"<>'1470000113'
and T0."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT CONCAT(CASE WHEN T1."ItemCode" like 'PC%' then 'ramesh@matangiindustries.com,'
				   			WHEN (T1."ItemCode" like 'DI%' OR T1."ItemCode" like 'OF%') then 'devarsh@matangiindustries.com,'
			  		   END
					  ,'mgrppc@matangiindustries.com,ea1@matangiindustries.com,exppc@matangiindustries.com') INTO EmailCC
FROM POR1 T1 WHERE T1."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		MailID:= 'purchasemgr1@matangiindustries.com,purchase@matangiindustries.com,sanjay@matangiindustries.com,deepak@matangiindustries.com,purchase4@matangiindustries.com';
		Mobile := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'A';
		Mobi_TYPE := 'Po Generated PC,SC/DI,OF';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

--------------------------------------- Sample Ready ---------------------------------

IF (:object_type = 'SPLREQ' AND (:transaction_type = 'A' or :transaction_type = 'U')) THEN

	select count(T0."DocEntry") INTO Temp from "@SAMPLEREQH" T0 JOIN "@SAMPLEREQD" T1 ON T0."DocEntry" = T1."DocEntry" WHERE T1."U_SampleReady" = 'Yes' AND T0."DocEntry" = :list_of_cols_val_tab_del;

	If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM "@SAMPLEREQH" T0 WHERE T0."DocEntry"= :list_of_cols_val_tab_del;

		select oslp."Email" into MailID from oqut
		join oslp on oqut."SlpCode" = oslp."SlpCode"
		join "@SAMPLEREQH" on "@SAMPLEREQH"."U_ReqDocEntry" = oqut."DocEntry"
		where "@SAMPLEREQH"."DocEntry" = :list_of_cols_val_tab_del ;
		Mobile := '';
		EmailCC := 'salesmgr@matangiindustries.com,custsupport@matangiindustries.com';
		EmailBCC := 'sap2@matangiindustries.com,sap@matangiindustries.com';
		ObjectType := 'S';
		Mobi_TYPE := 'Sample Request (QC & RND)';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (1000,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

---------------------------------------Sample Request Feedback (PSS, Fail)--------------------------------------------------------
IF (:object_type = '23' AND :transaction_type IN ('A','U')) THEN

    SELECT COUNT(*) INTO Temp
    FROM QUT1
    WHERE "DocEntry" = :list_of_cols_val_tab_del
      AND "U_PSS"       = 'Yes'
      AND "U_ResFrCust" = 'Fail';

    IF :Temp > 0 THEN

    SELECT "DocEntry" INTO DocEntry FROM oqut WHERE "DocEntry"=:list_of_cols_val_tab_del;

/*	SELECT T1."Email", T1."Memo" INTO MailID, EmailCC
	FROM OQUT T0 left JOIN OSLP T1 on T1."SlpCode" = T0."SlpCode"
	WHERE T0."DocEntry" = :list_of_cols_val_tab_del;*/

		MailID := 'sap1@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap1@matangiindustries.com';
		ObjectType := 'D';
		Mobi_TYPE := 'Sample Req Feedback PSS';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (459,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;

    END IF;

END IF;

--- Purchase Request to Purchase Order Generated : PC,SC/DI,OF ----
IF (:object_type = '22' AND (:transaction_type IN ('A','U'))) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and (T1."ItemCode" like 'PC%' OR T1."ItemCode" like 'DI%' OR T1."ItemCode" like 'OF%') AND T1."BaseType"='1470000113'
and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		Select DISTINCT CONCAT(CASE WHEN T1."ItemCode" like 'PC%' then 'ramesh@matangiindustries.com,'
						   			WHEN (T1."ItemCode" like 'DI%' OR T1."ItemCode" like 'OF%') then 'devarsh@matangiindustries.com,'
					  		   END
							  ,'mgrppc@matangiindustries.com,ea1@matangiindustries.com,exppc@matangiindustries.com') INTO EmailCC
		FROM POR1 T1 WHERE T1."DocEntry"=DocEntry;

		MailID:= 'purchasemgr1@matangiindustries.com,purchase@matangiindustries.com,sanjay@matangiindustries.com,deepak@matangiindustries.com,purchase4@matangiindustries.com';
		Mobile := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'B';
		Mobi_TYPE := 'Pr to Po Generated PC,SC/DI,OF';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

----------------------------------------------- Debit Note --------------------------------------------------------
IF (:object_type = '19' AND (:transaction_type IN ('A','U'))) THEN

    SELECT COUNT(*) INTO Temp FROM ORPC WHERE "DocEntry" = :list_of_cols_val_tab_del;

    IF :Temp > 0 THEN

        SELECT STRING_AGG("E_MailL", ',') INTO MailID
        FROM (
            SELECT DISTINCT T1."E_MailL"
            FROM OCRD T0
            INNER JOIN OCPR T1 ON T0."CardCode" = T1."CardCode"
            INNER JOIN ORPC T2 ON T0."CardCode" = T2."CardCode"
            WHERE T2."CANCELED" = 'N' AND T2."DocEntry" = :list_of_cols_val_tab_del
        ) P;

        SELECT
            "DocEntry",
            LTRIM(
                CASE
                    WHEN LEFT("CardCode",4) IN ('VIRD','VIRI','VPRD','VPRI','VPPD','VORD','VORI')
                        THEN 'purchasemgr1@matangiindustries.com,accounts8@matangiindustries.com'
                    WHEN LEFT("CardCode",4) IN ('VEXP','VFAS','VGPR','VLAB')
                        THEN 'purchasemgr@matangiindustries.com,accounts8@matangiindustries.com'
                    ELSE ''
                END ||
                CASE "BPLId"
                    WHEN 3 THEN ',amstore1@matangiindustries.com'
                    WHEN 4 THEN ',storemgr1@matangiindustries.com'
                    ELSE ''
                END ||
                ',intaudit.mgr@matangiindustries.com',
            ','),

            CASE
                WHEN LEFT("CardCode",4) IN ('VIRD','VIRI','VPRD','VPRI','VPPD','VORD','VORI') THEN 'E'
                WHEN LEFT("CardCode",4) IN ('VEXP','VFAS','VGPR','VLAB') THEN 'D'
            END

        INTO DocEntry, EmailCC, ObjectType
        FROM ORPC
        WHERE "DocEntry" = :list_of_cols_val_tab_del;

        Mobile := '';
        EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
        Mobi_TYPE := 'Debit Note';
        SELECT CURRENT_SCHEMA INTO DBName FROM Dummy;

        IF (:DBName = 'MILIVE') THEN
            CALL "MOBIALERT"."Add_Config_Proc" (119, :DocEntry, :transaction_type, :MailID, :Mobile, :EmailCC, :EmailBCC, :ObjectType, :Mobi_TYPE);
        END IF;

    END IF;
END IF;

-------------------------------------Sales Order PI ------------------------------------------------------------------------------------
IF (:object_type = '17' AND (:transaction_type IN ('A','U'))) THEN

	select count(*) into Temp from ordr where "CardCode" LIKE 'C_E%' and "DocEntry"=:list_of_cols_val_tab_del;

	If :Temp > 0 then

	SELECT T0."DocEntry" INTO DocEntry FROM ordr T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

	SELECT T2."Email", T2."Memo" INTO MailID, EmailCC
	FROM ORDR T0 INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode" INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
	WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

	IF :EmailCC IS NULL OR :EmailCC = '' THEN
            EmailCC := 'bde1@matangiindustries.com';
        ELSE
            EmailCC := :EmailCC || ',bde1@matangiindustries.com';
    END IF;

			Mobile := '';
			EmailBCC := 'sap1@matangiindustries.com,sap2@matangiindustries.com,sap@matangiindustries.com';
			ObjectType :='M';
			Mobi_TYPE := 'Sales Order PI';
			Select CURRENT_SCHEMA Into DBName from Dummy;
			If(:DBName = 'MILIVE') Then
				CALL "MOBIALERT"."Add_Config_Proc" (117,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
			END IF;
	End If;
End If;
----------------------------------------------------------Sales Order SC---------------------------------------------------------------------
IF (:object_type = '17' AND (:transaction_type IN ('A','U'))) THEN

	select count(*) into Temp from ordr where "CardCode" LIKE 'C_E%' and "DocEntry"=:list_of_cols_val_tab_del;

	If :Temp > 0 then

	SELECT T0."DocEntry" INTO DocEntry FROM ordr T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

	SELECT T2."Email", T2."Memo" INTO MailID, EmailCC
	FROM ORDR T0 INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode" INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
	WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

	IF :EmailCC IS NULL OR :EmailCC = '' THEN
            EmailCC := 'bde1@matangiindustries.com';
        ELSE
            EmailCC := :EmailCC || ',bde1@matangiindustries.com';
    END IF;

			Mobile := '';
			EmailBCC := 'sap1@matangiindustries.com,sap2@matangiindustries.com,sap@matangiindustries.com';
			ObjectType :='P';
			Mobi_TYPE := 'Sales Order SC';
			Select CURRENT_SCHEMA Into DBName from Dummy;
			If(:DBName = 'MILIVE') Then
				CALL "MOBIALERT"."Add_Config_Proc" (117,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
			END IF;
	End If;
End If;

-------------------------------------Sales Order Layouts ------------------------------------------------------------------------------------
IF (:object_type = '17' AND (:transaction_type IN ('A','U'))) THEN

	select count(*) into Temp from ordr where "CardCode" LIKE 'C_E%' and "DocEntry"=:list_of_cols_val_tab_del;

	If :Temp > 0 then

	SELECT T0."DocEntry" INTO DocEntry FROM ordr T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

	SELECT T2."Email", T2."Memo" INTO MailID, EmailCC
	FROM ORDR T0 INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode" INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
	WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

	IF :EmailCC IS NULL OR :EmailCC = '' THEN
            EmailCC := 'bde1@matangiindustries.com';
        ELSE
            EmailCC := :EmailCC || ',bde1@matangiindustries.com';
    END IF;

			Mobile := '';
			EmailBCC := 'sap1@matangiindustries.com,sap2@matangiindustries.com,sap@matangiindustries.com';
			ObjectType :='I';
			Mobi_TYPE := 'Sales Order Layouts';
			Select CURRENT_SCHEMA Into DBName from Dummy;
			If(:DBName = 'MILIVE') Then
				CALL "MOBIALERT"."Add_Config_Proc" (117,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
			END IF;
	End If;
End If;
--------------------------------------------------------------------------------------------------------------------------------------------
-----------------------------------------------------Sales Order SC (Domestic)---------------------------------------------------------------------------------
IF (:object_type = '17' AND (:transaction_type IN ('A','U'))) THEN

	select count(*) into Temp from ordr where "CardCode" LIKE 'C_D%' and "DocEntry"=:list_of_cols_val_tab_del;

	If :Temp > 0 then

	SELECT T0."DocEntry" INTO DocEntry FROM ordr T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

	SELECT T2."Email", T2."Memo" INTO MailID, EmailCC
	FROM ORDR T0 INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode" INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
	WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

	IF :EmailCC IS NULL OR :EmailCC = '' THEN
            EmailCC := 'bde1@matangiindustries.com';
        ELSE
            EmailCC := :EmailCC || ',bde1@matangiindustries.com';
    END IF;

			Mobile := '';
			EmailBCC := 'sap1@matangiindustries.com,sap2@matangiindustries.com,sap@matangiindustries.com';
			ObjectType :='F';
			Mobi_TYPE := 'Sales Order SC';
			Select CURRENT_SCHEMA Into DBName from Dummy;
			If(:DBName = 'MILIVE') Then
				CALL "MOBIALERT"."Add_Config_Proc" (117,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
			END IF;
	End If;
End If;
-----------------------------------------------------------------------------------------------------------------------------------------------
-----------------------------------AR Invoice Generated---------------------------------------------------------------------------------
---Sales Invoice Generate alert to Business Head(SC,DI,OF)----
IF (:object_type = '13' AND (:transaction_type = 'A')) THEN

select count(*) into Temp from OINV T0 Inner Join NNM1 T1 On T0."Series"=T1."Series"
Where T0."CANCELED"='N' and Left(T0."CardCode",3) in ('COE','COD','CID','CIE')
and (T1."SeriesName" like 'DM%' OR T1."SeriesName" like 'EX%' OR T1."SeriesName" like 'ET%' OR T1."SeriesName" like 'DT%') and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OINV T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID:= 'devarsh@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'A';
		Mobi_TYPE := 'A/R Invoice Generated ';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (1113,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
-----------------------------------AR Invoice Generated---------------------------------------------
---Sales Invoice Generate alert to Business Head(PC)----
IF (:object_type = '13' AND (:transaction_type = 'A')) THEN

select count(*) into Temp from OINV T0 Inner Join NNM1 T1 On T0."Series"=T1."Series"
Where T0."CANCELED"='N' and Left(T0."CardCode",3) in ('CPE','CPD')
and (T1."SeriesName" like 'DM%' OR T1."SeriesName" like 'EX%' OR T1."SeriesName" like 'ET%' OR T1."SeriesName" like 'DT%') and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OINV T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID:= 'ramesh@matangiindustries.com,pclead@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'I';
		Mobi_TYPE := 'A/R Invoice Generated ';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (1113,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

-------------------------------------------- Sample Request ----------------------------------------------------------
/*IF (:object_type = '23' AND (:transaction_type = 'A')) THEN

select count(*) into Temp from OQUT T0 JOIN QUT1 T1 ON T0."DocEntry" = T1."DocEntry"
Where T0."CANCELED"='N' AND T1."U_Department" = 'QC' and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OQUT T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID := 'qc@matangiindustries.com,qclab@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'K';
		Mobi_TYPE := 'Sample Request';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (459,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;*/
-------------------------------------------- Sample Request (Copy) ----------------------------------------------------------
IF (:object_type = '23' AND (:transaction_type = 'A')) THEN

    select count(*) into Temp
    from OQUT T0 JOIN QUT1 T1 ON T0."DocEntry" = T1."DocEntry"
    Where T0."CANCELED"='N'
    AND T1."U_Department" IN ('QC', 'RND')
    and T0."DocEntry"=:list_of_cols_val_tab_del;

    If :Temp > 0 then

        SELECT T0."DocEntry" INTO DocEntry
        FROM OQUT T0
        WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

        SELECT COUNT(*) INTO TempQC
        FROM QUT1
        WHERE "DocEntry" = :DocEntry
        AND "U_Department" = 'QC';

        SELECT COUNT(*) INTO TempRND
        FROM QUT1
        WHERE "DocEntry" = :DocEntry
        AND "U_Department" = 'RND';

        IF :TempQC > 0 AND :TempRND > 0 THEN

            -- Both QC and RND
            MailID := 'qc@matangiindustries.com,qclab@matangiindustries.com,rnd@matangiindustries.com,rnd2@matangiindustries.com,srtechad.rnd@matangiindustries.com';

        ELSEIF :TempQC > 0 THEN

            -- QC only
            MailID := 'qc@matangiindustries.com,qclab@matangiindustries.com';

        ELSEIF :TempRND > 0 THEN

            -- RND only
            MailID := 'rnd@matangiindustries.com,rnd2@matangiindustries.com,srtechad.rnd@matangiindustries.com';

        END IF;

        Mobile := '';
        EmailCC := '';
        EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com,sap1@matangiindustries.com';
        ObjectType := 'K';
        Mobi_TYPE := 'Sample Request';

        Select CURRENT_SCHEMA Into DBName from Dummy;

        If(:DBName = 'MILIVE') Then
            CALL "MOBIALERT"."Add_Config_Proc"
            (459,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
        END IF;

    End If;
End If;
------------------------------------------------RND-OF MOBIALERT----------------------------------
IF (:object_type = '23' AND (:transaction_type = 'A')) THEN

select count(*) into Temp from OQUT T0 join QUT1 T1 ON T0."DocEntry" = T1."DocEntry"
where T0."CANCELED" = 'N' and ifnull(T1."U_Department",'') = 'RND' and ifnull(T1."U_Division",'') = 'OF' and T0."DocEntry" = :list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OQUT T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID := 'ogops@minalspecialities.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com,sap1@matangiindustries.com';
		ObjectType := 'M';
		Mobi_TYPE := 'Sample Request';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (459,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
---------------------------------------Sample Request Invoice generated------------------------------------------------

IF (:object_type = '13' AND :transaction_type = 'A') THEN

    SELECT COUNT(*) INTO Temp FROM OINV T0
    INNER JOIN INV1 T1 ON T0."DocEntry" = T1."DocEntry"
    LEFT JOIN QUT1 T2 ON T1."BaseEntry" = T2."DocEntry" AND T1."BaseLine" = T2."LineNum" AND T1."BaseType" = 23
    LEFT JOIN OQUT T3 ON T2."DocEntry" = T3."DocEntry"
    WHERE T0."DocEntry" = :list_of_cols_val_tab_del
    AND T0."CANCELED" = 'N' AND T3."DocEntry" IS NOT NULL;

    IF :Temp > 0 THEN

        SELECT T0."DocEntry" INTO DocEntry FROM OINV T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

        SELECT IFNULL(T2."Email",'')
        INTO MailID
        FROM OINV T0
            INNER JOIN OSLP T2
                ON T0."SlpCode" = T2."SlpCode"
        WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

        Mobile := '';
        EmailCC := 'bde1@matangiindustries.com';
        EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com,sap1@matangiindustries.com';
		ObjectType := 'M';
		Mobi_TYPE := 'AR Invoice';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (1113,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
    END IF;
END IF;
----------------------------- PR Generated - QuotePilot --------------------------------------------
IF (:object_type = '1470000113' AND (:transaction_type IN ('A'))) THEN

	select count(T0."DocEntry") INTO Temp
	from OPRQ T0
	JOIN PRQ1 T1 ON T0."DocEntry" = T1."DocEntry"
	JOIN OITM T2 ON T2."ItemCode" = T1."ItemCode"
	WHERE (T1."ItemCode" LIKE 'OF%' OR T1."ItemCode" LIKE 'PC%' or T1."ItemCode" LIKE 'SC%' or T1."ItemCode" LIKE 'DI%') and T2."U_QPSendRFQ" = 'Yes'
	and T0."DocEntry"=:list_of_cols_val_tab_del;

	If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPRQ T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		MailID = 'app.test@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com,sap1@matangiindustries.com';
		ObjectType := 'R';
		Mobi_TYPE := 'PR Generated - QuotePilot';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (334,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

--- Direct Purchase Order Generated : PC,SC/DI,OF   (DJ) ----
IF (:object_type = '22' AND (:transaction_type = 'A')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and (T1."ItemCode" like 'PC%' OR T1."ItemCode" like 'DI%' OR T1."ItemCode" like 'OF%') AND T1."BaseType"<>'1470000113'
and T0."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE WHEN T1."ItemCode" like 'PC%' then 'pclead@matangiindustries.com'
				   			WHEN (T1."ItemCode" like 'DI%' OR T1."ItemCode" like 'OF%') then 'pclead@matangiindustries.com'
			  		   END
					  ) INTO MailID
FROM POR1 T1 WHERE T1."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		--MailID:= '';
		Mobile := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'F';
		Mobi_TYPE := 'PO Generated PC,DI,OF - MILIVE (DJ)';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;


--- Purchase Request to Purchase Order Generated : PC,SC/DI,OF    (DJ) ----
IF (:object_type = '22' AND (:transaction_type IN ('A','U'))) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and (T1."ItemCode" like 'PC%' OR T1."ItemCode" like 'DI%' OR T1."ItemCode" like 'OF%') AND T1."BaseType"='1470000113'
and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		Select DISTINCT (CASE WHEN T1."ItemCode" like 'PC%' then 'pclead@matangiindustries.com'
						   			WHEN (T1."ItemCode" like 'DI%' OR T1."ItemCode" like 'OF%') then 'pclead@matangiindustries.com'
					  		   END
							  ) INTO MailID
		FROM POR1 T1 WHERE T1."DocEntry"=DocEntry;

		--MailID:= '';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'G';
		Mobi_TYPE := 'PR to PO Generated PC,SC/DI,OF - MILIVE (DJ)';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;


---Purchase Request to PO Generate Alert for Unit-I   (DJ)----
IF (:object_type = '22' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and T1."BaseType"='1470000113' and T2."ItmsGrpCod" in ('109','110','111','112','114','115','117','119') and T0."BPLId"='3' and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID:= 'pclead@matangiindustries.com';
		Mobile := '';
		EmailCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		EmailBCC := '';
		ObjectType := 'E';
		Mobi_TYPE := 'PO Generate for PR MILIVE U1 (DJ)';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;


----------------------------- GRN of RM is generated  (DJ) --------------------------------------------
IF (:object_type = '20' AND (:transaction_type = 'A' or :transaction_type = 'U')) THEN

	select count(T0."DocEntry") INTO Temp from OPDN T0 JOIN PDN1 T1 ON T0."DocEntry" = T1."DocEntry"
	WHERE (T1."ItemCode" LIKE 'OFRM%' or T1."ItemCode" LIKE 'DIRM%') and T1."ItemCode" <> 'DIRM0019' and T1."ItemCode" <> 'DIRM0030' and T1."ItemCode" <> 'DIRM0045' and T0."DocEntry"=:list_of_cols_val_tab_del;

	If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPDN T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		MailID = 'pclead@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap2@matangiindustries.com';
		ObjectType := 'K';
		Mobi_TYPE := 'RM GRN Generated - MILIVE (DJ)';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (120,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
----------------------------- Engg & Service Purchase Request updated  --------------------------------------------
IF (:object_type = '1470000113' AND (:transaction_type = 'U')) THEN

	select count(T0."DocEntry") INTO Temp from OPRQ T0
INNER JOIN PRQ1 T1 ON T0."DocEntry" = T1."DocEntry"
INNER JOIN OBPL T2 ON T0."BPLId" = T2."BPLId"
LEFT JOIN (SELECT OW."DocEntry",MAX(WD."UpdateDate") AS "FinalApprovalDate",COUNT(DISTINCT OW."WddCode") AS "ApprovalCycleCount" FROM OWDD OW
    		INNER JOIN WDD1 WD ON OW."WddCode" = WD."WddCode"
		    WHERE OW."ObjType" = '1470000113' AND WD."Status" = 'Y'
		    GROUP BY OW."DocEntry") T3 ON T0."DocEntry" = T3."DocEntry"
WHERE T0."DocStatus" = 'O' AND T0."CANCELED" = 'N' AND (T1."ItemCode" LIKE 'E%' OR T1."ItemCode" LIKE 'SER%')
    AND T1."OpenQty" > 0 AND (T3."ApprovalCycleCount" > 1 OR T0."UpdateDate" > T0."DocDate") AND T0."DocEntry"=:list_of_cols_val_tab_del;

	If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPRQ T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		MailID = 'sap@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com';
		ObjectType := 'P';
		Mobi_TYPE := 'Engg_Service PR Updated';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (334,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
----------------------------- GRN of RM is generated Import Charges Unit - I --------------------------------------------
IF (:object_type = '20' AND (:transaction_type = 'A')) THEN

SELECT COUNT(DISTINCT T0."DocEntry") INTO Temp
FROM OPDN T0
INNER JOIN PDN1 T1 ON T0."DocEntry" = T1."DocEntry"
WHERE T0."DocEntry" =:list_of_cols_val_tab_del
  AND T0."CANCELED" = 'N'
  AND T0."BPLId" = '3'
  AND IFNULL(T1."U_ImportCharges", '') NOT IN ('', 'No');

	If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPDN T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		MailID = 'stores@matangiindustries.com,amstore1@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com';
		ObjectType := 'O';
		Mobi_TYPE := 'SAP Alert: Landed Cost Require U1';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (120,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
----------------------------- GRN of RM is generated Import Charges Unit - II --------------------------------------------
IF (:object_type = '20' AND (:transaction_type = 'A')) THEN
SELECT COUNT(DISTINCT T0."DocEntry") INTO Temp
FROM OPDN T0
INNER JOIN PDN1 T1 ON T0."DocEntry" = T1."DocEntry"
WHERE T0."DocEntry" =:list_of_cols_val_tab_del
  AND T0."CANCELED" = 'N'
  AND T0."BPLId" = '4'
  AND IFNULL(T1."U_ImportCharges", '') NOT IN ('', 'No');

	If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPDN T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

		MailID = 'amstore2@matangiindustries.com,store2@matangiindustries.com';
		Mobile := '';
		EmailCC := 'storemgr1@matangiindustries.com';
		EmailBCC := 'sap@matangiindustries.com';
		ObjectType := 'T';
		Mobi_TYPE := 'SAP Alert: Landed Cost Require U2';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (120,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
---Sales Order Generate alert to Business Head(PC)----
/*IF (:object_type = '17' AND (:transaction_type = 'A')) THEN

select count(*) into Temp from ORDR T0
where T0."CANCELED"='N'  and (T0."CardCode" like 'CPE%' or T0."CardCode" like 'CPD%') and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM ORDR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;
		MailID:= 'pclead@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := '';
		ObjectType := 'V';
		Mobi_TYPE := 'Sales Order(PCLead) ';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (117,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
*/
------------------------------------------------QC-Parameter Trigger----------------------------------------------------------------------
IF (:object_type = 'Q_QCTS' AND (:transaction_type = 'A' OR :transaction_type = 'U')) THEN

    SELECT T0."Code"
    INTO DocEntry
    FROM "@Q_QCTS" T0
    WHERE T0."Code" = :list_of_cols_val_tab_del;

    IF :DocEntry IS NOT NULL THEN

		MailID = 'qc@matangiindustries.com,unithead2@matangiindustries.com,pcplant2@matangiindustries.com,productionmgr2@matangiindustries.com,productionpc@matangiindustries.com,unithead1@matangiindustries.com,mgrproductionpc2@matangiindustries.com,qa@matangiindustries.com,qaqcmgr@matangiindustries.com';
		Mobile := '';
		EmailCC := '';
		EmailBCC := 'sap@matangiindustries.com,sap1@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'Q';
		Mobi_TYPE := 'QC Parameters';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (6363,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
---------Purchase Order Material Rpt Trigger CSGST----------------------
IF (:object_type = '22' AND (:transaction_type = 'U' OR :transaction_type = 'A')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and T1."TaxCode" like 'CSGST%'
and (T1."ItemCode" Not like '%SER%')
and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE
WHEN (T1."ItemCode" like '%RM%' OR T1."ItemCode" like '%FG%' OR T1."ItemCode" like '%TR%' OR T1."ItemCode" like '%PM%') then 'purchase@matangiindustries.com,sanjay@matangiindustries.com,purchase4@matangiindustries.com'
WHEN (T1."ItemCode" Not like '%RM%' OR T1."ItemCode" Not like '%FG%' OR T1."ItemCode" Not like '%TR%' OR T1."ItemCode" like '%PM%') then 'purchase3@matangiindustries.com,ampurchase@matangiindustries.com'
			  		   END) INTO MailID
FROM POR1 T1 WHERE  T1."TaxCode" like 'CSGST%' and (T1."ItemCode" Not like '%SER%') and T1."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE
WHEN (T1."ItemCode" like '%RM%' OR T1."ItemCode" like '%FG%' OR T1."ItemCode" like '%TR%' OR T1."ItemCode" like '%PM%') then 'purchasemgr1@matangiindustries.com'
WHEN (T1."ItemCode" Not like '%RM%' OR T1."ItemCode" Not like '%FG%' OR T1."ItemCode" Not like '%TR%' OR T1."ItemCode" like '%PM%') then 'purchasemgr@matangiindustries.com'
			  		   END) INTO EmailCC
FROM POR1 T1 WHERE  T1."TaxCode" like 'CSGST%' and (T1."ItemCode" Not like '%SER%') and T1."DocEntry"=:list_of_cols_val_tab_del;

		--EmailCC:='sap@matangiindustries.com';
		Mobile := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com,sap1@matangiindustries.com';
		ObjectType := 'H';
		Mobi_TYPE := 'Po Generated Material CSGST';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
---------Purchase Order Material Rpt Trigger IGST----------------------
IF (:object_type = '22' AND (:transaction_type = 'U' OR :transaction_type = 'A')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and T1."TaxCode" like 'IGST%'
and (T1."ItemCode" Not like '%SER%')
and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE
WHEN (T1."ItemCode" like '%RM%' OR T1."ItemCode" like '%FG%' OR T1."ItemCode" like '%TR%' OR T1."ItemCode" like '%PM%') then 'purchase@matangiindustries.com,sanjay@matangiindustries.com,purchase4@matangiindustries.com'
WHEN (T1."ItemCode" Not like '%RM%' OR T1."ItemCode" Not like '%FG%' OR T1."ItemCode" Not like '%TR%' OR T1."ItemCode" like '%PM%') then 'purchase3@matangiindustries.com,ampurchase@matangiindustries.com'
			  		   END) INTO MailID
FROM POR1 T1 WHERE  T1."TaxCode" like 'IGST%' and (T1."ItemCode" Not like '%SER%') and T1."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE
WHEN (T1."ItemCode" like '%RM%' OR T1."ItemCode" like '%FG%' OR T1."ItemCode" like '%TR%' OR T1."ItemCode" like '%PM%') then 'purchasemgr1@matangiindustries.com'
WHEN (T1."ItemCode" Not like '%RM%' OR T1."ItemCode" Not like '%FG%' OR T1."ItemCode" Not like '%TR%' OR T1."ItemCode" like '%PM%') then 'purchasemgr@matangiindustries.com'
			  		   END) INTO EmailCC
FROM POR1 T1 WHERE  T1."TaxCode" like 'IGST%' and (T1."ItemCode" Not like '%SER%') and T1."DocEntry"=:list_of_cols_val_tab_del;

		--EmailCC:='sap@matangiindustries.com';
		Mobile := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com,sap1@matangiindustries.com';
		ObjectType := 'I';
		Mobi_TYPE := 'Po Generated Material IGST';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
---------Purchase Order Service Rpt Trigger CSGST----------------------
IF (:object_type = '22' AND (:transaction_type = 'U' OR :transaction_type = 'A')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and T1."TaxCode" like 'CSGST%'
and (T1."ItemCode" like '%SER%')
and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE WHEN (T1."ItemCode" like '%SER%') then 'purchase3@matangiindustries.com,ampurchase@matangiindustries.com' END) INTO MailID
FROM POR1 T1 WHERE  T1."TaxCode" like 'CSGST%' and (T1."ItemCode" like '%SER%') and T1."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE WHEN (T1."ItemCode" like '%SER%') then 'purchasemgr@matangiindustries.com' END) INTO EmailCC
FROM POR1 T1 WHERE  T1."TaxCode" like 'CSGST%' and (T1."ItemCode" like '%SER%') and T1."DocEntry"=:list_of_cols_val_tab_del;

		--EmailCC:='sap@matangiindustries.com';
		Mobile := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'J';
		Mobi_TYPE := 'Po Generated Service CSGST';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;
---------Purchase Order Service Rpt Trigger IGST----------------------
IF (:object_type = '22' AND (:transaction_type = 'U' OR :transaction_type = 'A')) THEN

select count(*) into Temp from OPOR T0
Inner Join POR1 T1 on T0."DocEntry"=T1."DocEntry"
Inner Join OITM T2 on T1."ItemCode"=T2."ItemCode"
where T0."CANCELED"='N' and T1."TaxCode" like 'IGST%'
and (T1."ItemCode" like '%SER%')
and T0."DocEntry"=:list_of_cols_val_tab_del;

If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OPOR T0 WHERE T0."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE WHEN (T1."ItemCode" like '%SER%') then 'purchase3@matangiindustries.com,ampurchase@matangiindustries.com' END) INTO MailID
FROM POR1 T1 WHERE  T1."TaxCode" like 'IGST%' and (T1."ItemCode" like '%SER%') and T1."DocEntry"=:list_of_cols_val_tab_del;

Select DISTINCT (CASE WHEN (T1."ItemCode" like '%SER%') then 'purchasemgr@matangiindustries.com' END) INTO EmailCC
FROM POR1 T1 WHERE  T1."TaxCode" like 'IGST%' and (T1."ItemCode" like '%SER%') and T1."DocEntry"=:list_of_cols_val_tab_del;

		--EmailCC:='sap@matangiindustries.com';
		Mobile := '';
		EmailBCC := 'sap@matangiindustries.com,sap2@matangiindustries.com';
		ObjectType := 'K';
		Mobi_TYPE := 'Po Generated Service IGST';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
		CALL "MOBIALERT"."Add_Config_Proc" (122,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

-------------------------------------------------------------------------
-- AR Invoice: send mail when an item is invoiced for the FIRST time
-------------------------------------------------------------------------
IF (:object_type = '13' AND :transaction_type = 'A') THEN

	-- Count lines in this invoice whose item has never appeared on any other AR invoice
	SELECT COUNT(*) INTO Temp
	FROM INV1 T1
	INNER JOIN OINV T0 ON T0."DocEntry" = T1."DocEntry"
	WHERE T1."DocEntry" = :list_of_cols_val_tab_del
	  AND T0."CANCELED" = 'N'                 -- skip cancellation documents
	  AND T1."ItemCode" IS NOT NULL           -- skip service-type lines
	  AND NOT EXISTS (
	        SELECT 1
	        FROM INV1 X
	        WHERE X."ItemCode" = T1."ItemCode"
	          AND X."DocEntry" <> T1."DocEntry"   -- any OTHER invoice
	  );

	IF :Temp > 0 THEN

		SELECT T0."DocEntry" INTO DocEntry FROM OINV T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

		SELECT T2."Email", T2."Memo" INTO MailID, EmailCC
		FROM OINV T0
		INNER JOIN OCRD T1 ON T0."CardCode" = T1."CardCode"
		INNER JOIN OSLP T2 ON T1."SlpCode" = T2."SlpCode"
		WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

		MailID     := 'rndhead@matangiindustries.com,rnd@matangiindustries.com,rnd2@matangiindustries.com';
		EmailCC    := 'bde1@matangiindustries.com';
		Mobile     := '';
		EmailBCC   := 'sap1@matangiindustries.com';
		ObjectType := 'P';
		Mobi_TYPE  := 'First AR Invoice for Item';

		SELECT CURRENT_SCHEMA INTO DBName FROM DUMMY;
		IF (:DBName = 'MILIVE') THEN
			CALL "MOBIALERT"."Add_Config_Proc" (1113, :DocEntry, :transaction_type, :MailID, :Mobile, :EmailCC, :EmailBCC, :ObjectType, :Mobi_TYPE);
			--
		END IF;

	END IF;
END IF;

-----------------------------Sample Request: Response from Customer Notification Email to RND------------------------------------------------------

IF (:object_type = '23' AND :transaction_type = 'U') THEN

	select count(*) into Temp
	from OQUT T0
	JOIN QUT1 T1 ON T0."DocEntry" = T1."DocEntry"
	Where T0."DocEntry" = :list_of_cols_val_tab_del
	  AND T0."CANCELED" = 'N'
	  AND T1."U_Department" = 'RND'
	  AND IFNULL(TO_NVARCHAR(T1."U_ResFrCust"), '') <> ''
	  AND IFNULL(TO_NVARCHAR(T1."U_ResFrCust"), '') <>
	      IFNULL((SELECT TO_NVARCHAR(A."U_ResFrCust")
	              FROM ADO1 A
	              WHERE A."ObjType" = '23'
	                AND A."DocEntry" = T1."DocEntry"
	                AND A."LineNum"  = T1."LineNum"
	                AND A."LogInstanc" = (SELECT MAX(B."LogInstanc") FROM ADOC B
	                                      WHERE B."ObjType" = '23' AND B."DocEntry" = T1."DocEntry")
	             ), '');

	If :Temp > 0 then

		SELECT T0."DocEntry" INTO DocEntry FROM OQUT T0 WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

		SELECT
			CASE
				WHEN IFNULL(TRIM(T1."Email"), '') <> '' AND IFNULL(TRIM(T1."Memo"), '') <> ''
					THEN TRIM(T1."Email") || ',' || TRIM(T1."Memo")
				WHEN IFNULL(TRIM(T1."Email"), '') <> ''
					THEN TRIM(T1."Email")
				ELSE IFNULL(TRIM(T1."Memo"), '')
			END
		INTO EmailCC
		FROM OQUT T0
		LEFT JOIN OSLP T1 ON T1."SlpCode" = T0."SlpCode"
		WHERE T0."DocEntry" = :list_of_cols_val_tab_del;

		MailID := 'rndhead@matangiindustries.com,rnd@matangiindustries.com,rnd2@matangiindustries.com';
		Mobile := '';
		EmailBCC := 'sap1@matangiindustries.com';
		ObjectType := 'L';
		Mobi_TYPE := 'Sample Request Response';
		Select CURRENT_SCHEMA Into DBName from Dummy;
		If(:DBName = 'MILIVE') Then
			CALL "MOBIALERT"."Add_Config_Proc" (459,:DocEntry,:transaction_type,:MailID,:Mobile,:EmailCC,:EmailBCC,:ObjectType,:Mobi_TYPE);
		END IF;
	End If;
End If;

--SELECT * FROM View_Objdet
-- Select the return values
select :error, :error_message FROM dummy;

End;