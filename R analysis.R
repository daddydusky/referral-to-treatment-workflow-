library(DBI)
library(RPostgres)

# Prompt for password
pg_password <- readline(prompt = "Enter your PostgreSQL password: ")

# Connect to PostgreSQL
con <- dbConnect(
  RPostgres::Postgres(),
  dbname = "nhs_rtt",        
  host = "localhost",         
  port = 5432,                
  user = "postgres",    
  password = pg_password
)

# Test connection
dbListTables(con)

provider_data <- dbGetQuery(con, "SELECT * FROM provider_summary")
specialty_data <- dbGetQuery(con, "SELECT * FROM specialty_summary")

##trusts handling backlogs efficiently

library(dplyr)

provider_data <- provider_data %>%
  mutate(efficiency_score = performance_18_weeks / waiting_list) %>%
  arrange(desc(efficiency_score))

head(provider_data, 10)  # Top 10 most efficient

##identifies specialties with high backlog and long waits

specialty_data <- specialty_data %>%
  mutate(risk_score = waiting_list * long_waiters) %>%
  arrange(desc(risk_score))

head(specialty_data, 10)  # Top 10 high-risk specialties

##correlation analysis
###relationship between hospitals waiting list and the best performance. 

cor(provider_data$waiting_list, provider_data$performance_18_weeks, 
    use = "complete.obs")

library(ggplot2)
ggplot(provider_data, aes(x = waiting_list, y = performance_18_weeks)) +
  geom_point(color="blue", size=3) +
  geom_smooth(method="lm", color="red") +
  labs(title="Waiting List vs 18-Week Performance",
       x="Waiting List (Patients)",
       y="% Treated Within 18 Weeks")

###------THE END-----

