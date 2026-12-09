resource "cloudflare_r2_bucket" "postgres-cosmos-backup" {
  account_id    = "de346322c951eb2e500a79df4f02317f"
  name          = "postgres-cosmos-backup"
  storage_class = "Standard"
  jurisdiction  = "eu"
}

# Baskit's Firebase CNAME and TXT were removed in the dashboard (now an AAAA 100:: record,
# not managed here). Drop them from state without touching Cloudflare.
removed {
  from = cloudflare_dns_record.baskit

  lifecycle {
    destroy = false
  }
}

removed {
  from = cloudflare_dns_record.baskit_verification

  lifecycle {
    destroy = false
  }
}
