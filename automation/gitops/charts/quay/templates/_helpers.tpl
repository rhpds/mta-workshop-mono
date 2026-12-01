{{- define "quay.labels" -}}
app.kubernetes.io/name: quay
app.kubernetes.io/part-of: mta-workshop-mono
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "quay.hostname" -}}
{{- if and .Values.registry.hostname (ne .Values.registry.hostname "") -}}
{{- .Values.registry.hostname -}}
{{- else if and .Values.deployer.domain (ne .Values.deployer.domain "") -}}
{{- printf "quay.%s" .Values.deployer.domain -}}
{{- else -}}
{{- "" -}}
{{- end -}}
{{- end -}}
