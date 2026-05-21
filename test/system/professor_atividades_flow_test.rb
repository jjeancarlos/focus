require "application_system_test_case"

class ProfessorAtividadesFlowTest < ApplicationSystemTestCase
  test "professor creates turma activity" do
    visit new_session_path

    fill_in "email_address", with: users(:two).email_address
    fill_in "password", with: "password"
    click_on "Entrar"

    visit new_professor_turma_atividade_path(turmas(:one), tipo: "leitura")

    find("input[name='atividade[titulo]']").set("Leitura criada no sistema")
    find("textarea[name='atividade[descricao]']").set("Atividade criada pelo fluxo do professor")
    find("textarea[name='atividade[conteudo]']").set("Texto base para a turma")
    find("input[name='atividade[xp_base]']").set("35")

    within("[data-question-item][data-question-index='0']") do
      find("textarea[name='atividade[perguntas_form][0][enunciado]']").set("Qual é o tema do texto?")
      option_inputs = all("input[name='atividade[perguntas_form][0][opcoes][]']", visible: :all)
      option_inputs[0].set("Amizade")
      option_inputs[1].set("Esporte")
      option_inputs[2].set("Chuva")
      option_inputs[3].set("Férias")
      find("select[name='atividade[perguntas_form][0][correta_index]']").find("option", text: "Opção A").select_option
    end

    find("input[type='submit'][value='Criar atividade']", visible: :all).click

    assert_text "Atividade da turma criada com sucesso."
    assert_text "Leitura criada no sistema"
  end
end
