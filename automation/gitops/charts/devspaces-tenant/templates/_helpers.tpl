{{- define "devspaces-tenant.labels" -}}
app.kubernetes.io/name: devspaces-tenant
app.kubernetes.io/part-of: mta-workshop-mono
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "devspaces-tenant.llmEnabled" -}}
{{- if or .Values.llm.enabled (and .Values.llm.model (ne .Values.llm.model "")) -}}true{{- end -}}
{{- end -}}

{{- define "devspaces-tenant.llmSecretName" -}}
{{- if and .Values.llm.existingSecret (ne .Values.llm.existingSecret "") -}}
{{- .Values.llm.existingSecret -}}
{{- else -}}
{{- .Values.llm.secretName | default "opencode-llm" -}}
{{- end -}}
{{- end -}}

{{- define "devspaces-tenant.createLlmSecret" -}}
{{- if and (include "devspaces-tenant.llmEnabled" .) (not (and .Values.llm.existingSecret (ne .Values.llm.existingSecret ""))) .Values.llm.apiKey (ne .Values.llm.apiKey "") -}}true{{- end -}}
{{- end -}}
