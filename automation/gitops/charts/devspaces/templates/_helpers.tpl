{{- define "devspaces.labels" -}}
app.kubernetes.io/name: devspaces
app.kubernetes.io/part-of: mta-workshop-mono
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}
