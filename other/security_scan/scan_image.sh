#!/bin/bash

echo "Grype Scanning Image $DOCKER_IMAGE Started"
# skopeo copy docker://$DOCKER_IMAGE oci:/tmp/oci-image:latest
mkdir /tmp/scans
# umoci unpack --rootless --image /tmp/oci-image:latest /tmp/flattened-bundle
syft $DOCKER_IMAGE   --scope squashed  -o cyclonedx-json="/tmp/scans/sbom.json"
# syft dir:/tmp/flattened-bundle/rootfs/ --base-path /tmp/flattened-bundle/rootfs/ -o cyclonedx-json="/tmp/scans/sbom.json"
grype db update
grype /tmp/scans/sbom.json --sort-by=severity --output=template --template=/app/assets/tsv.tmpl --file=/tmp/scans/vulnerabilities.csv
ssconvert -I Gnumeric_stf:stf_assistant -O "separator=\t" /tmp/scans/vulnerabilities.csv /tmp/scans/vulnerabilities.xlsx

echo "Grype Scanning Image $DOCKER_IMAGE Completed"

echo "Git secrets scanning Image $DOCKER_IMAGE Started"
mkdir /tmp/image-export/
mkdir /tmp/unpacked-fs/
skopeo copy docker://$DOCKER_IMAGE dir:/tmp/image-export/
cp /tmp/image-export/*.json /tmp/unpacked-fs/

# Extract all layer tarballs (handles both gzip-compressed and uncompressed tar layers)
for layer in /tmp/image-export/*; do
  name=$(basename "$layer")
  mkdir -p "/tmp/unpacked-fs/$name"
  tar --no-same-permissions --no-same-owner -xf "$layer" -C "/tmp/unpacked-fs/$name" 2>/dev/null
  rmdir "/tmp/unpacked-fs/$name" 2>/dev/null || true
done


gitleaks dir /tmp/unpacked-fs/ -v --report-format json --report-path /tmp/scans/gitleaks-report.json

echo "Git secrets scanning Image $DOCKER_IMAGE Completed"
