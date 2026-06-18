{{- define "multitier-chart.name" -}}
multitier
{{- end }}

{{- define "multitier-chart.backendName" -}}
{{ include "multitier-chart.name" . }}-backend
{{- end }}

{{- define "multitier-chart.frontendName" -}}
{{ include "multitier-chart.name" . }}-frontend
{{- end }}
