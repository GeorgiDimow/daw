{{/* Call with (dict "root" $ "component" "backend"). */}}
{{- define "daw.selectorLabels" -}}
app.kubernetes.io/name: daw
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{- define "daw.image" -}}
{{ .root.Values.image.repository }}/daw-{{ .component }}:{{ required "image.tag is required" .root.Values.image.tag }}
{{- end }}

{{/* The password is URL-safe (hex), so it can go straight into the connection string. */}}
{{- define "daw.databaseEnv" -}}
- name: POSTGRES_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ .Values.existingSecret }}
      key: postgres-password
- name: DATABASE_URL
  value: postgresql+psycopg://{{ .Values.database.user }}:$(POSTGRES_PASSWORD)@{{ .Values.database.host }}:5432/{{ .Values.database.name }}
{{- end }}

{{- define "daw.podSecurityContext" -}}
runAsNonRoot: true
seccompProfile:
  type: RuntimeDefault
{{- end }}

{{- define "daw.containerSecurityContext" -}}
allowPrivilegeEscalation: false
readOnlyRootFilesystem: true
capabilities:
  drop: [ALL]
{{- end }}
