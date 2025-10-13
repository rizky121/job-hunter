class CreateJobs < ActiveRecord::Migration[8.0]
  def change
    create_table :jobs do |t|
      t.string     :title, null: false
      t.text       :description
      t.string     :location
      t.text       :job_url
      t.string     :salary_range
      t.date       :posted_date
      t.belongs_to :company, null: false, foreign_key: true

      t.timestamps
    end
  end
end
