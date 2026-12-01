{{/*
Tenant namespace layout (workshop):
  <user>-mta         — Tackle / MigIQ / LLM config
  <user>-coolstore   — coolstore runtime target
  <user>-petclinic   — petclinic demo app
  <user>-devspaces   — OpenShift Dev Spaces DevWorkspace
*/}}
{{- define "bootstrap-tenant.appNamespace" -}}
{{- $app := .app -}}
{{- $root := .root -}}
{{- if and $root.Values.tenant.namespace (ne $root.Values.tenant.namespace "") (eq $app "mta") -}}
{{- $root.Values.tenant.namespace -}}
{{- else -}}
{{- printf "%s-%s" $root.Values.tenant.user $app -}}
{{- end -}}
{{- end -}}

{{- define "bootstrap-tenant.namespace" -}}
{{- include "bootstrap-tenant.appNamespace" (dict "root" . "app" "mta") -}}
{{- end -}}

{{- define "bootstrap-tenant.coolstoreNamespace" -}}
{{- include "bootstrap-tenant.appNamespace" (dict "root" . "app" "coolstore") -}}
{{- end -}}

{{- define "bootstrap-tenant.petclinicNamespace" -}}
{{- include "bootstrap-tenant.appNamespace" (dict "root" . "app" "petclinic") -}}
{{- end -}}

{{- define "bootstrap-tenant.devspacesNamespace" -}}
{{- include "bootstrap-tenant.appNamespace" (dict "root" . "app" "devspaces") -}}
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

{{/* Workshop images: in-cluster Quay (ConfigMap mta-registry) or values.registry */}}
{{- define "bootstrap-tenant.registryPrefix" -}}
{{- if and .Values.registry.imagePrefix (ne .Values.registry.imagePrefix "") -}}
{{- .Values.registry.imagePrefix | trimSuffix "/" -}}
{{- else if and .Values.registry.host (ne .Values.registry.host "") -}}
{{- printf "%s/%s" .Values.registry.host (.Values.registry.organization | default "mta") -}}
{{- else -}}
{{- "" -}}
{{- end -}}
{{- end -}}
