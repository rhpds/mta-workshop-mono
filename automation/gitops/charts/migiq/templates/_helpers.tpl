{{- define "migiq.labels" -}}
app.kubernetes.io/name: migiq
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: mta-workshop-mono
{{- end -}}

{{- define "migiq.llmEnabled" -}}
{{- if and .Values.llm .Values.llm.model (ne .Values.llm.model "") -}}true{{- end -}}
{{- end -}}

{{- define "migiq.llmSecretName" -}}
{{- if and .Values.llm.existingSecret (ne .Values.llm.existingSecret "") -}}
{{- .Values.llm.existingSecret -}}
{{- else -}}
{{- .Values.llm.secretName | default "opencode-llm" -}}
{{- end -}}
{{- end -}}

{{- define "migiq.createLlmSecret" -}}
{{- if and (include "migiq.llmEnabled" .) .Values.createSecret (not (and .Values.llm.existingSecret (ne .Values.llm.existingSecret ""))) .Values.llm.apiKey (ne .Values.llm.apiKey "") -}}true{{- end -}}
{{- end -}}

{{/* Gateway needs a credential source: apiKey, existingSecret, or external secret (createSecret=false). */}}
{{- define "migiq.gatewayEnabled" -}}
{{- if and (include "migiq.llmEnabled" .) (or (and .Values.llm.apiKey (ne .Values.llm.apiKey "")) (and .Values.llm.existingSecret (ne .Values.llm.existingSecret "")) (not .Values.createSecret)) -}}true{{- end -}}
{{- end -}}

{{- define "migiq.gatewayName" -}}
{{- if and .Values.migiq.gatewayRef (ne .Values.migiq.gatewayRef "") -}}
{{- .Values.migiq.gatewayRef -}}
{{- else -}}
{{- .Values.llm.gateway.name | default "vllm-openai" -}}
{{- end -}}
{{- end -}}

{{/* Konveyor Gateway wants host without trailing /v1 */}}
{{- define "migiq.gatewayEndpoint" -}}
{{- $u := .Values.llm.baseUrl | default "" | trimSuffix "/" -}}
{{- if hasSuffix "/v1" $u -}}
{{- trimSuffix "/v1" $u -}}
{{- else -}}
{{- $u -}}
{{- end -}}
{{- end -}}
