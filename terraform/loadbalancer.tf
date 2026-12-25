resource "google_compute_global_address" "lb_ip" {
  name = "${var.app_name}-lb-ip"

  depends_on = [google_project_service.required["compute.googleapis.com"]]
}

resource "google_compute_region_network_endpoint_group" "cloudrun_neg" {
  name                  = "${var.app_name}-serverless-neg"
  network_endpoint_type = "SERVERLESS"
  region                = var.region

  cloud_run {
    service = google_cloud_run_v2_service.app.name
  }

  depends_on = [google_project_service.required["compute.googleapis.com"]]
}

resource "google_compute_backend_service" "app" {
  name                  = "${var.app_name}-backend"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  protocol              = "HTTP"

  backend {
    group = google_compute_region_network_endpoint_group.cloudrun_neg.id
  }
}

resource "google_compute_url_map" "https" {
  name            = "${var.app_name}-https-url-map"
  default_service = google_compute_backend_service.app.id
}

resource "google_compute_ssl_policy" "modern" {
  name            = "${var.app_name}-tls-policy"
  profile         = "MODERN"
  min_tls_version = "TLS_1_2"

  depends_on = [google_project_service.required["compute.googleapis.com"]]
}

resource "google_compute_managed_ssl_certificate" "app" {
  name = "${var.app_name}-cert-${substr(sha256(var.domain_name), 0, 8)}"

  managed {
    domains = [var.domain_name]
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [google_project_service.required["compute.googleapis.com"]]
}

resource "google_compute_target_https_proxy" "app" {
  name             = "${var.app_name}-https-proxy"
  url_map          = google_compute_url_map.https.id
  ssl_certificates = [google_compute_managed_ssl_certificate.app.id]
  ssl_policy       = google_compute_ssl_policy.modern.id
}

resource "google_compute_global_forwarding_rule" "https" {
  name                  = "${var.app_name}-https-forwarding-rule"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_protocol           = "TCP"
  port_range            = "443"
  ip_address            = google_compute_global_address.lb_ip.id
  target                = google_compute_target_https_proxy.app.id
}

# HTTP (:80) -> HTTPS (:443) redirect
resource "google_compute_url_map" "http_redirect" {
  name = "${var.app_name}-http-redirect-url-map"

  default_url_redirect {
    https_redirect         = true
    redirect_response_code = "MOVED_PERMANENTLY_DEFAULT"
    strip_query            = false
  }

  depends_on = [google_project_service.required["compute.googleapis.com"]]
}

resource "google_compute_target_http_proxy" "http_redirect" {
  name    = "${var.app_name}-http-proxy"
  url_map = google_compute_url_map.http_redirect.id
}

resource "google_compute_global_forwarding_rule" "http_redirect" {
  name                  = "${var.app_name}-http-forwarding-rule"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_protocol           = "TCP"
  port_range            = "80"
  ip_address            = google_compute_global_address.lb_ip.id
  target                = google_compute_target_http_proxy.http_redirect.id
}

# DNS A record in an existing authoritative Cloud DNS public zone
data "google_dns_managed_zone" "primary" {
  name = var.dns_managed_zone_name

  depends_on = [google_project_service.required["dns.googleapis.com"]]
}

resource "google_dns_record_set" "app" {
  name         = "${trimsuffix(var.domain_name, ".")}."
  type         = "A"
  ttl          = 300
  managed_zone = data.google_dns_managed_zone.primary.name
  rrdatas      = [google_compute_global_address.lb_ip.address]
}
