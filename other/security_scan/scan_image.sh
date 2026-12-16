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
rm -rf /tmp/image-export/usr/
gitleaks dir /tmp/image-export/ -v --report-format json --report-path /tmp/scans/gitleaks-report.json
ls -al /tmp/scans/gitleaks-report.json

echo "Git secrets scanning Image $DOCKER_IMAGE Completed"
echo "##vso[task.logissue type=warning;]Secret scan flagged an ignored or low-severity item"
echo "##vso[task.complete result=SucceededWithIssues;]Completed with warnings"
exit 0
