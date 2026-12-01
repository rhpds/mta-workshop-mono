{{- define "bootstrap-tenant.namespace" -}}
{{- if and .Values.tenant.namespace (ne .Values.tenant.namespace "") -}}
{{- .Values.tenant.namespace -}}
{{- else -}}
{{- printf "mta-%s" .Values.tenant.user -}}
{{- end -}}
{{- end -}}

{{- define "bootstrap-tenant.llmEnabled" -}}
{{- if and .Values.llm .Values.llm.model (ne .Values.llm.model "") -}}true{{- end -}}
{{- end -}}

{{- define "bootstrap-tenant.llmSecretName" -}}
{{- if and .Values.llm.existingSecret (ne .Values.llm.existingSecret "") -}}
{{- .Values.llm.existingSecret -}}
{{- else -}}
{{- .Values.llm.secretName | default "opencode-llm" -}}
{{- end -}}
{{- end -}}

{{- define "bootstrap-tenant.createLlmSecret" -}}
{{- if and (include "bootstrap-tenant.llmEnabled" .) (not (and .Values.llm.existingSecret (ne .Values.llm.existingSecret ""))) .Values.llm.apiKey (ne .Values.llm.apiKey "") -}}true{{- end -}}
{{- end -}}

{{/* Konveyor Gateway wants host without trailing /v1 */}}
{{- define "bootstrap-tenant.gatewayEndpoint" -}}
{{- $u := .Values.llm.baseUrl | default "" | trimSuffix "/" -}}
{{- if hasSuffix "/v1" $u -}}
{{- trimSuffix "/v1" $u -}}
{{- else -}}
{{- $u -}}
{{- end -}}
{{- end -}}
