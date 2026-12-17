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
crane export $DOCKER_IMAGE - | tar -xf - -C /tmp/image-export/

# Start: Remove false positive locations
rm -rf /tmp/image-export/usr/
rm -rf /tmp/image-export/app/sri-manifest.json
# End: Remove false positive locations

gitleaks dir /tmp/image-export/ -v --report-format json --report-path /tmp/scans/gitleaks-report.json --exit-code 2 --config /app/assets/gitleaks-config.toml
EXIT_CODE=$?
ls -al /tmp/scans/gitleaks-report.json

if [ $EXIT_CODE -eq 2 ]; then
  echo "##vso[task.logissue type=warning;]Gitleaks flagged potential secrets. Review gitleaks-report.json."
  echo "##vso[task.complete result=SucceededWithIssues;]Secret scan completed with warnings"
  exit 0
elif [ $EXIT_CODE -ne 0 ]; then
  echo "##vso[task.logissue type=error;]Gitleaks failed to run (exit code $EXIT_CODE)."
  exit $EXIT_CODE
fi

echo "Git secrets scanning Image $DOCKER_IMAGE Completed"
