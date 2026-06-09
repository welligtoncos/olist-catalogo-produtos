output "workgroup_name" {
  description = "Name of the Athena comercial workgroup."
  value       = aws_athena_workgroup.comercial.name
}

output "athena_results_path" {
  description = "S3 path where Athena query results are stored."
  value       = local.athena_results
}

output "named_query_names" {
  description = "Names of the saved Athena named queries."
  value = [
    aws_athena_named_query.top_categorias_volume.name,
    aws_athena_named_query.ticket_medio_categoria.name,
    aws_athena_named_query.produtos_pesados.name,
    aws_athena_named_query.matriz_preco_categoria.name,
  ]
}
