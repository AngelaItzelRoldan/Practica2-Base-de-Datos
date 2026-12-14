SELECT indice_des,count(*) AS mediciones,round(avg(consumo_total),2) AS media FROM fact_consumo_agua JOIN dim_indice_des USING(id_indice_des) GROUP BY indice_des ORDER BY indice_des;
