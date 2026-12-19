# Funções usadas pelos verificar.sh das aulas. Não rode este arquivo direto.
# Compatível com bash 3.2 (Mac) e Git Bash (Windows): nada de arrays associativos ou ${var,,}.

_OK=0
_FALHA=0

# checar "descrição" "dica se falhar" comando [args...]
checar() {
  _desc="$1"; _dica="$2"; shift 2
  if "$@" >/dev/null 2>&1; then
    printf "  ✅ %s\n" "$_desc"
    _OK=$((_OK + 1))
  else
    printf "  ❌ %s\n" "$_desc"
    [ -n "$_dica" ] && printf "     💡 %s\n" "$_dica"
    _FALHA=$((_FALHA + 1))
  fi
}

resultado() {
  echo
  if [ "$_FALHA" -eq 0 ]; then
    echo "🎉 Tudo certo! ($_OK de $_OK)"
  else
    echo "📝 Faltam $_FALHA de $((_OK + _FALHA)) itens. Ajuste e rode de novo; peça uma dica se travar."
  fi
  [ "$_FALHA" -eq 0 ]
}

# ---------- comparações ----------
igual()   { [ "$1" = "$2" ]; }
contem()  { case "$1" in *"$2"*) return 0 ;; esac; return 1; }
arquivo() { [ -f "$1" ]; }
arquivo_contem() { grep -q -- "$2" "$1" 2>/dev/null; }

# ---------- ambiente ----------
emulador_ok() { curl -fsS --max-time 2 --cacert "$AWS_CA_BUNDLE" "$AWS_ENDPOINT_URL/__admin/health" >/dev/null 2>&1; }
ambiente_ok() { [ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] && aws sts get-caller-identity >/dev/null 2>&1; }

# ---------- IAM ----------
existe_usuario() { aws iam get-user --user-name "$1"; }
existe_grupo()   { aws iam get-group --group-name "$1"; }
existe_role()    { aws iam get-role --role-name "$1"; }
existe_policy()  { aws iam get-policy --policy-arn "arn:aws:iam::000000000000:policy/$1"; }
usuario_no_grupo() {
  aws iam get-group --group-name "$2" --query "Users[].UserName" --output text | tr '\t' '\n' | grep -qx "$1"
}
policy_no_grupo() {
  aws iam list-attached-group-policies --group-name "$1" --query "AttachedPolicies[].PolicyName" --output text | tr '\t' '\n' | grep -qx "$2"
}
policy_no_usuario() {
  aws iam list-attached-user-policies --user-name "$1" --query "AttachedPolicies[].PolicyName" --output text | tr '\t' '\n' | grep -qx "$2"
}
policy_na_role() {
  aws iam list-attached-role-policies --role-name "$1" --query "AttachedPolicies[].PolicyName" --output text | tr '\t' '\n' | grep -qx "$2"
}
# simulacao <arn-do-principal> <acao> [<recurso>]  -> imprime allowed | implicitDeny | explicitDeny
simulacao() {
  aws iam simulate-principal-policy --policy-source-arn "$1" --action-names "$2" \
    ${3:+--resource-arns "$3"} --query "EvaluationResults[0].EvalDecision" --output text 2>/dev/null
}
permitido() { [ "$(simulacao "$@")" = "allowed" ]; }
# negado só passa com uma decisão de verdade (falha da simulação NÃO conta como negado)
negado()    { case "$(simulacao "$@")" in implicitDeny|explicitDeny) return 0 ;; esac; return 1; }

# ---------- S3 ----------
existe_bucket() { aws s3api head-bucket --bucket "$1"; }
existe_objeto() { aws s3api head-object --bucket "$1" --key "$2"; }

# ---------- SQS ----------
existe_fila() { aws sqs get-queue-url --queue-name "$1"; }
atributo_fila() {  # atributo_fila <fila> <Atributo>
  aws sqs get-queue-attributes --queue-url "$(aws sqs get-queue-url --queue-name "$1" --query QueueUrl --output text)" \
    --attribute-names "$2" --query "Attributes.$2" --output text 2>/dev/null
}

# ---------- Java ----------
# mvn_testes <padrão-de-teste>   roda testes do BoraShow (o perfil "emulador" liga sozinho quando o ambiente está ativo)
mvn_testes() { (cd borashow && ./mvnw -q -B test -Dtest="$1" -Dsurefire.failIfNoSpecifiedTests=false); }
