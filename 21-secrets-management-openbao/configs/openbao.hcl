ui = true
disable_mlock = true

storage "raft" {
  path    = "/openbao/file"
  node_id = "rocky-lab01-bao"
}

listener "tcp" {
  address     = "0.0.0.0:8200"
  tls_disable = true
}

api_addr     = "http://127.0.0.1:8200"
cluster_addr = "http://127.0.0.1:8201"
