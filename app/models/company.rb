class Company < ApplicationRecord
  has_many :jobs, dependent: :destroy

  validates :name, presence: true, uniqueness: true

  def self.ransackable_attributes(_auth_object = nil)
    %w[name logo_url]
  end

  def self.ransackable_associations(_auth_object = nil)
    %w[jobs]
  end
end

# == Schema Information
#
# Table name: companies
#
#  id         :bigint           not null, primary key
#  logo_url   :text
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
