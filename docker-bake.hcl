variable "REGISTRY" {
  default = "sandbox"
}

group "default" {
  targets = ["base", "dev", "slim", "full", "docker-vm"]
}

target "docker-vm" {
  context = "."
  target  = "docker-vm"
  tags    = ["${REGISTRY}:docker-vm"]
}

target "base" {
  context = "."
  target  = "base"
  tags    = ["${REGISTRY}:base"]
}

target "dev" {
  context = "."
  target  = "dev"
  tags    = ["${REGISTRY}:dev"]
}

target "slim" {
  context = "."
  target  = "slim"
  tags    = ["${REGISTRY}:slim"]
}

target "full" {
  context = "."
  target  = "full"
  tags    = ["${REGISTRY}:full", "${REGISTRY}:latest"]
}
