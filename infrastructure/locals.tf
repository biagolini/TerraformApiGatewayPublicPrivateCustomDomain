# ============================================================================
# Locals
# ============================================================================

locals {
  apis = {
    public = {
      name          = "${var.project_prefix}-api-public"
      endpoint_type = "REGIONAL"
    }
    private = {
      name          = "${var.project_prefix}-api-private"
      endpoint_type = "PRIVATE"
    }
  }
}
