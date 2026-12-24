
import {
  to = module.api.aws_dynamodb_table.herd
  id = "ranchhand-herd"
}

import {
  to = module.api.aws_cloudwatch_log_group.api
  id = "/aws/lambda/ranchhand-api"
}

import {
  to = module.api.aws_cloudwatch_log_group.api_gateway
  id = "/aws/apigateway/ranchhand-api"
}

import {
  to = module.api.aws_iam_role.api
  id = "ranchhand-api"
}

import {
  to = module.api.aws_iam_role_policy.api
  id = "ranchhand-api:ranchhand-api"
}

import {
  to = module.api.aws_lambda_function.api
  id = "ranchhand-api"
}

import {
  to = module.api.aws_lambda_permission.api_gateway
  id = "ranchhand-api/AllowApiGatewayInvoke"
}

import {
  to = module.api.aws_ssm_parameter.grafana_otlp_token
  id = "/ranchhand/grafana-otlp-token"
}

import {
  to = module.api.aws_apigatewayv2_api.api
  id = "rpkhxbz2ua"
}

import {
  to = module.api.aws_apigatewayv2_integration.api
  id = "rpkhxbz2ua/b28v6th"
}

import {
  to = module.api.aws_apigatewayv2_route.default
  id = "rpkhxbz2ua/x5x4qy1"
}

import {
  to = module.api.aws_apigatewayv2_stage.default
  id = "rpkhxbz2ua/$default"
}

# --- root ---

import {
  to = aws_ssm_parameter.grafana_loki_token
  id = "/ranchhand/grafana-loki-token"
}

# Log shipping: remove these if it is not enabled (grafana_loki_* unset).

import {
  to = aws_cloudwatch_log_group.promtail[0]
  id = "/aws/lambda/ranchhand-promtail"
}

import {
  to = aws_iam_role.promtail[0]
  id = "ranchhand-promtail"
}

import {
  to = aws_iam_role_policy.promtail[0]
  id = "ranchhand-promtail:ranchhand-promtail"
}

import {
  to = aws_lambda_function.promtail[0]
  id = "ranchhand-promtail"
}

import {
  to = aws_lambda_permission.promtail_logs[0]
  id = "ranchhand-promtail/AllowCloudWatchLogsInvoke"
}

import {
  to = aws_cloudwatch_log_subscription_filter.api_gateway[0]
  id = "/aws/apigateway/ranchhand-api|ranchhand-promtail"
}
