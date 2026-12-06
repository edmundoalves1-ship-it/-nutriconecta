# NutriConecta

Plataforma que conecta pessoas que buscam acompanhamento nutricional a nutricionistas, com comparação de preços transparente.

## Funcionalidades do MVP

- Busca de nutricionistas com filtros por preço (histograma), especialidade, modalidade, disponibilidade e CRN verificado
- Comparação de até 3 profissionais lado a lado
- Perfil do profissional com agenda de horários livres (14 dias)
- Agendamento com pagamento simulado (Pix, cartão, boleto) e comissão de 10% transparente
- Sala de consulta online (simulada) e avaliação após o atendimento
- Lembrete de consultas nas 48 h anteriores
- Área do nutricionista: cadastro, agenda, receita, comissão e Plano Premium (simulado)
- Moderação: verificação de CRN e ocultação de avaliações

## Como rodar

É um único arquivo estático. Abra `index.html` no navegador ou publique em qualquer hospedagem estática (GitHub Pages, Vercel, Netlify).

O app usa o **Supabase** como back-end (projeto `bspvulcfwfecmzhiumze`): login com e-mail e senha, perfis de nutricionistas, consultas e avaliações ficam no banco. Se o Supabase não responder, o app cai para o modo demonstração (dados só no navegador).

### Banco de dados (Supabase)

- `pros`: perfis de nutricionistas (um por usuário). `verified`, `reviews` e `is_sample` só podem ser alterados por admin; trocar o CRN volta para "em verificação".
- `bookings`: consultas. Preço, comissão (10%) e comprovante são definidos pelo servidor; um horário não pode ser reservado duas vezes; só dá para avaliar uma consulta realizada.
- `profiles`: nome de cada usuário (criado automaticamente no cadastro).
- `admins`: quem modera (verifica CRN, oculta avaliações, exclui perfis de exemplo).
- Todas as tabelas têm RLS: cada paciente só vê suas consultas; o nutricionista só vê as do seu consultório.

Para tornar alguém admin (depois que a pessoa criar a conta no site), rode no SQL Editor:

```sql
insert into public.admins select id from auth.users where email = 'email@exemplo.com';
```

### Configuração obrigatória no painel do Supabase

Em **Authentication → URL Configuration**, coloque o endereço do site publicado (ex.: `https://edmundoalves1-ship-it.github.io/-nutriconecta/`) em *Site URL* e em *Redirect URLs*. Sem isso, os links de confirmação de e-mail e de redefinição de senha apontam para `localhost`.

## Próximos passos

- Remover os perfis de exemplo quando houver nutricionistas reais
- Servidor de e-mail próprio (SMTP) no Supabase: o padrão tem limite baixo de envios
- Gateway de pagamento (Pix/cartão)
- Serviço de videochamada
- Verificação automatizada do CRN
