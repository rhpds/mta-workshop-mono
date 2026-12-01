{{- define "petclinic.labels" -}}
app.kubernetes.io/part-of: petclinic
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "petclinic.image" -}}
{{- if and .Values.image (ne .Values.image "") -}}
{{- .Values.image -}}
{{- else -}}
{{- fail "Set petclinic image (registry.imagePrefix/spring-petclinic:tag from in-cluster Quay)" -}}
{{- end -}}
{{- end -}}
