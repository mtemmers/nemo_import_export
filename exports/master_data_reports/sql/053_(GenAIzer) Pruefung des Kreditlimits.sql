SELECT CASE WHEN (customer_credit_limit_o_c <= 0) THEN 'check' ELSE 'ok' END AS STATUS FROM $schema.$table
