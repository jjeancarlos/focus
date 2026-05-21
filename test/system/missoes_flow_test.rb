require "application_system_test_case"

class MissoesFlowTest < ApplicationSystemTestCase
  test "student completes reading mission" do
    atividade = atividades(:leitura)
    visit new_session_path

    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Entrar"

    visit missoes_path
    click_on "Leitura Guiada"

    assert_text atividade.titulo
    find("label", text: "Um livro azul").click
    find("label", text: "Na escola").click

    assert_text "+"
    assert_text "Fazer outra missão"
    assert_text "Ver meu progresso"
  end

  test "student can receive turma activity without origin badge" do
    atividades(:leitura).update!(ativo: false)
    Atividade.create!(
      tipo: "leitura",
      escopo: "turma",
      professor: users(:two),
      turma: turmas(:one),
      titulo: "Leitura da turma A",
      descricao: "Missão criada para toda a turma A",
      conteudo: "Texto da turma.",
      perguntas: [ { "id" => "leitura_turma_1", "enunciado" => "Qual é o tema?", "opcoes" => ["Amizade", "Esporte", "Chuva", "Férias"], "correta_index" => 0 } ],
      xp_base: 35,
      ativo: true
    )

    visit new_session_path
    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Entrar"

    visit missao_path("leitura")

    assert_text "Leitura da turma A"
    assert_no_text "Atividade da turma"
    assert_no_text "Atividade individual"
  end
end
