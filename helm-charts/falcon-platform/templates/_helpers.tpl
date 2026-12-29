{{/* Expand the name of the chart */}}
{{- define "falcon-platform.name" -}}
{{- .Chart.Name }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "falcon-platform.fullname" -}}
{{- $name := .Chart.Name }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/* Create chart name and version as used by the chart label */}}
{{- define "falcon-platform.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/* Common labels */}}
{{- define "falcon-platform.labels" -}}
helm.sh/chart: {{ include "falcon-platform.chart" . }}
{{ include "falcon-platform.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
crowdstrike.com/provider: crowdstrike
{{- end }}

{{/* Selector labels */}}
{{- define "falcon-platform.selectorLabels" -}}
app.kubernetes.io/name: {{ include "falcon-platform.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/* Component namespaces */}}
{{- define "falcon-platform.componentNamespaces" -}}
{{- $namespaces := list -}}
{{- if and (index .Values "falcon-sensor").enabled (index .Values "falcon-sensor").namespaceOverride -}}
{{- $namespaces = append $namespaces (index .Values "falcon-sensor").namespaceOverride -}}
{{- end -}}
{{- if and (index .Values "falcon-kac").enabled (index .Values "falcon-kac").namespaceOverride -}}
{{- $namespaces = append $namespaces (index .Values "falcon-kac").namespaceOverride -}}
{{- end -}}
{{- if and (index .Values "falcon-image-analyzer").enabled (index .Values "falcon-image-analyzer").namespaceOverride -}}
{{- $namespaces = append $namespaces (index .Values "falcon-image-analyzer").namespaceOverride -}}
{{- end -}}
{{- $namespaces | uniq | join "," -}}
{{- end }}

{{/*
Comma-separated list of sensitive values set as plain Helm values in the falcon-platform values. Helm stores
release values unencrypted in the release Secret, so NOTES.txt warns about each one. Subchart notes aren't
shown for an umbrella chart, so this covers every enabled component.
*/}}
{{- define "falcon-platform.plainTextSensitiveValues" -}}
{{- $values := list -}}
{{- if ((.Values.global).falcon).cid -}}{{- $values = append $values "global.falcon.cid" -}}{{- end -}}
{{- if ((.Values.global).containerRegistry).configJSON -}}{{- $values = append $values "global.containerRegistry.configJSON" -}}{{- end -}}
{{- range $chart := list "falcon-sensor" "falcon-kac" -}}
{{- $component := index $.Values $chart | default dict -}}
{{- if $component.enabled -}}
{{- range $key, $value := $component.falcon | default dict -}}
{{- if and $value (has (lower $key) (list "cid" "provisioning_token")) -}}{{- $values = append $values (printf "%s.falcon.%s" $chart $key) -}}{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- $sensor := index .Values "falcon-sensor" | default dict -}}
{{- if $sensor.enabled -}}
{{- if (($sensor.node).image).registryConfigJSON -}}{{- $values = append $values "falcon-sensor.node.image.registryConfigJSON" -}}{{- end -}}
{{- if ((($sensor.container).image).pullSecrets).registryConfigJSON -}}{{- $values = append $values "falcon-sensor.container.image.pullSecrets.registryConfigJSON" -}}{{- end -}}
{{- if (($sensor.container).aitap).aidrCollectorApiToken -}}{{- $values = append $values "falcon-sensor.container.aitap.aidrCollectorApiToken" -}}{{- end -}}
{{- end -}}
{{- $kac := index .Values "falcon-kac" | default dict -}}
{{- if and $kac.enabled ($kac.image).registryConfigJSON -}}{{- $values = append $values "falcon-kac.image.registryConfigJSON" -}}{{- end -}}
{{- $iar := index .Values "falcon-image-analyzer" | default dict -}}
{{- if $iar.enabled -}}
{{- range $key := list "cid" "clientID" "clientSecret" "dockerAPIToken" -}}
{{- if index ($iar.crowdstrikeConfig | default dict) $key -}}{{- $values = append $values (printf "falcon-image-analyzer.crowdstrikeConfig.%s" $key) -}}{{- end -}}
{{- end -}}
{{- if ($iar.image).registryConfigJSON -}}{{- $values = append $values "falcon-image-analyzer.image.registryConfigJSON" -}}{{- end -}}
{{- range $key := list "HTTP_PROXY" "HTTPS_PROXY" -}}
{{- if regexMatch "://[^/@]+@" (toString (index ($iar.proxyConfig | default dict) $key | default "")) -}}{{- $values = append $values (printf "falcon-image-analyzer.proxyConfig.%s (credentials in the URL)" $key) -}}{{- end -}}
{{- end -}}
{{- end -}}
{{- join ", " $values -}}
{{- end -}}
