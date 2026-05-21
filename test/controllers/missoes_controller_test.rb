require "test_helper"

class MissoesControllerTest < ActionDispatch::IntegrationTest
  include SessionTestHelper

  setup do
    @aluno = users(:one)
    @professor = users(:two)
    @atividade = atividades(:leitura)
  end

  test "index considers turma and individual scoped activities" do
    sign_in_as(@aluno)

    get missoes_path

    assert_response :success
    assert_select "a", text: /Leitura Guiada/
    assert_select "a", text: /Missão de Foco/
  end

  test "show can load turma activity when system one is inactive" do
    sign_in_as(@aluno)
    atividades(:leitura).update!(ativo: false)
    Atividade.create!(
      tipo: "leitura",
      escopo: "turma",
      professor: @professor,
      turma: turmas(:one),
      titulo: "Leitura da turma A",
      descricao: "Missão criada para toda a turma A",
      conteudo: "Texto da turma.",
      perguntas: [ { "id" => "leitura_turma_1", "enunciado" => "Qual é o tema?", "opcoes" => ["Amizade", "Esporte", "Chuva", "Férias"], "correta_index" => 0 } ],
      xp_base: 35,
      ativo: true
    )

    get missao_path("leitura")

    assert_response :success
    assert_match "Leitura da turma A", response.body
  end

  test "show can load individual activity when system one is inactive" do
    sign_in_as(@aluno)
    atividades(:foco).update!(ativo: false)
    Atividade.create!(
      tipo: "foco",
      escopo: "individual",
      professor: @professor,
      turma: turmas(:one),
      aluno: @aluno,
      titulo: "Foco individual da aluna um",
      descricao: "Missão criada só para a aluna um",
      imagem_url: "sala_aula.jpeg",
      perguntas: [ { "id" => "foco_individual_1", "tempo_exibicao" => 1, "imagem_url" => "sala_aula.jpeg", "enunciado" => "Qual objeto aparece primeiro?", "opcoes" => ["Um livro", "Uma árvore", "Um carro", "Um sapato"], "correta_index" => 0 } ],
      xp_base: 45,
      ativo: true
    )

    get missao_path("foco")

    assert_response :success
    assert_match "Foco individual da aluna um", response.body
  end

  test "student without turma only sees system activities" do
    sign_in_as(users(:six))
    atividades(:leitura).update!(ativo: false)

    get missao_path("leitura")

    assert_redirected_to missoes_path
    follow_redirect!
    assert_match "Quase lá! Esta missão estará disponível em breve.", response.body
  end

  test "requires authentication" do
    get missoes_path

    assert_redirected_to new_session_path(return_to: missoes_path)
  end

  test "allows aluno to access missions index" do
    sign_in_as(@aluno)

    get missoes_path

    assert_response :success
    assert_select "h1", "Escolha sua Missão"
  end

  test "blocks professor from missions" do
    sign_in_as(@professor)

    get missoes_path

    assert_redirected_to root_path
  end

  test "show starts current mission session" do
    sign_in_as(@aluno)

    get missao_path(@atividade.tipo)

    assert_response :success
    assert_equal @atividade.id, session[:missao_atual]["atividade_id"]
  end

  test "responder creates tentativa and redirects to result" do
    sign_in_as(@aluno)
    get missao_path(@atividade.tipo)

    assert_difference("Tentativa.count", 1) do
      post responder_missao_path(@atividade.tipo), params: {
        respostas: {
          "leitura_1" => "0",
          "leitura_2" => "1"
        }
      }
    end

    tentativa = Tentativa.order(:id).last
    assert_redirected_to resultado_missao_path(@atividade.tipo, tentativa_id: tentativa.id)
  end

  test "resultado only opens own tentativa" do
    sign_in_as(@aluno)
    tentativa = @aluno.tentativas.create!(atividade: @atividade, tipo_missao: @atividade.tipo, pontuacao: 1, tempo_gasto: 10, xp_ganho: 20, concluida_em: Time.current)

    get resultado_missao_path(@atividade.tipo, tentativa_id: tentativa.id)

    assert_response :success
    assert_select "h1", text: /\+20 XP/
  end
end
