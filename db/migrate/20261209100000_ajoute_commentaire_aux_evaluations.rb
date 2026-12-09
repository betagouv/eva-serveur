class AjouteCommentaireAuxEvaluations < ActiveRecord::Migration[8.0]
  def change
    add_column :evaluations, :commentaire, :text
  end
end
