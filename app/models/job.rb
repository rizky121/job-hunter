class Job < ApplicationRecord
  belongs_to :company

  delegate :name, to: :company, prefix: true, allow_nil: true

  validates :title, presence: true

  def self.ransackable_attributes(_auth_object = nil)
    %w[id title location posted_date salary_range]
  end

  def self.ransackable_associations(_auth_object = nil)
    %w[company]
  end

  def search_google_link
    "https://www.google.com/search?q=#{company&.name} - vacancies #{title}"
  end
end

# == Schema Information
#
# Table name: jobs
#
#  id           :bigint           not null, primary key
#  description  :text
#  job_url      :text
#  location     :string
#  posted_date  :date
#  salary_range :string
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  company_id   :bigint           not null
#
# Indexes
#
#  index_jobs_on_company_id  (company_id)
#
# Foreign Keys
#
#  fk_rails_...  (company_id => companies.id)
#
