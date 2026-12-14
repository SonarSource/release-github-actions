#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
gradle_file=$(mktemp "$script_dir/.test-build.gradle.XXXXXX")
trap 'rm -f -- "$gradle_file"' EXIT

write_fixture() {
  cat > "$gradle_file" <<'EOF'
dependency 'org.sonarsource.javascript:sonar-javascript-plugin-zip:14.7.0.46738'
dependency 'com.sonarsource.security:sonar-security-plugin:12.14.0.51823'
dependency 'com.sonarsource.security:sonar-security-java-frontend-plugin:12.14.0.51823'
EOF
}

run_update() {
  BUILD_GRADLE_FILE="$gradle_file" RELEASE_VERSION=14.8.0.47000 \
    PLUGIN_NAME="$1" PLUGIN_ARTIFACTS="$2" bash "$script_dir/update_analyzer_version.sh"
}

write_fixture
run_update javascript ''
diff -u "$gradle_file" - <<'EOF'
dependency 'org.sonarsource.javascript:sonar-javascript-plugin-zip:14.8.0.47000'
dependency 'com.sonarsource.security:sonar-security-plugin:12.14.0.51823'
dependency 'com.sonarsource.security:sonar-security-java-frontend-plugin:12.14.0.51823'
EOF

write_fixture
run_update test ' security,, javascript, '
diff -u "$gradle_file" - <<'EOF'
dependency 'org.sonarsource.javascript:sonar-javascript-plugin-zip:14.8.0.47000'
dependency 'com.sonarsource.security:sonar-security-plugin:14.8.0.47000'
dependency 'com.sonarsource.security:sonar-security-java-frontend-plugin:12.14.0.51823'
EOF

write_fixture
run_update security ''
diff -u "$gradle_file" - <<'EOF'
dependency 'org.sonarsource.javascript:sonar-javascript-plugin-zip:14.7.0.46738'
dependency 'com.sonarsource.security:sonar-security-plugin:14.8.0.47000'
dependency 'com.sonarsource.security:sonar-security-java-frontend-plugin:14.8.0.47000'
EOF

write_fixture
original_contents=$(cat "$gradle_file")
if output=$(run_update test 'security,missing' 2>&1); then
  echo 'Expected the update to fail when an explicit artifact is missing.' >&2
  exit 1
fi
[[ "$output" == *"No plugin coordinate found for 'missing'"* ]]
[[ $(cat "$gradle_file") == "$original_contents" ]]

if output=$(run_update test ' , , ' 2>&1); then
  echo 'Expected the update to fail when every explicit entry is blank.' >&2
  exit 1
fi
[[ "$output" == *"No plugin artifacts were specified."* ]]
[[ $(cat "$gradle_file") == "$original_contents" ]]

cat > "$gradle_file" <<'EOF'
dependency 'org.sonarsource.java:sonar-java-plugin:9.0.0.60184'
dependency 'org.sonarsource.java:sonar-java-symbolic-execution-plugin:8.24.0.2319'
dependency 'org.sonarsource.javascript:sonar-javascript-plugin-zip:14.7.0.46738'
EOF
run_update java ''
diff -u "$gradle_file" - <<'EOF'
dependency 'org.sonarsource.java:sonar-java-plugin:14.8.0.47000'
dependency 'org.sonarsource.java:sonar-java-symbolic-execution-plugin:14.8.0.47000'
dependency 'org.sonarsource.javascript:sonar-javascript-plugin-zip:14.7.0.46738'
EOF

echo 'Update Analyzer tests passed.'
