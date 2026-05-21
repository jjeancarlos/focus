class AdjustForeignKeysForScopedAtividades < ActiveRecord::Migration[8.1]
  def change
    remove_foreign_key :users, :turmas
    add_foreign_key :users, :turmas, on_delete: :nullify

    remove_foreign_key :atividades, column: :professor_id
    add_foreign_key :atividades, :users, column: :professor_id, on_delete: :cascade

    remove_foreign_key :atividades, :turmas
    add_foreign_key :atividades, :turmas, on_delete: :cascade

    remove_foreign_key :atividades, column: :aluno_id
    add_foreign_key :atividades, :users, column: :aluno_id, on_delete: :cascade
  end
end
