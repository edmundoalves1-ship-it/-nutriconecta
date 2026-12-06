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

Fora do Claude, o app roda em **modo demonstração**: os dados ficam salvos só no navegador (localStorage), com perfis de exemplo fictícios.

## Próximos passos

- Banco de dados e autenticação reais (ex.: Supabase)
- Gateway de pagamento (Pix/cartão)
- Serviço de videochamada
- Verificação automatizada do CRN
