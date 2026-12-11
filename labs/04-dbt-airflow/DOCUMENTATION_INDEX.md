# 📚 Lab 04 Documentation Index

## 🚀 Quick Navigation

### **For Data Loading (Step 2)**

You are here: **Step 2 - Load sample data into sales_lakehouse**

| Document | Purpose | Read Time |
|---|---|---|
| **[QUICKSTART_LOAD_DATA.md](QUICKSTART_LOAD_DATA.md)** | ⚡ Fast 3-minute guide | 3 min |
| **[LOAD_SALES_INSTRUCTIONS.md](LOAD_SALES_INSTRUCTIONS.md)** | 📖 Complete step-by-step guide | 10 min |
| **[DATA_IMPORT_SUMMARY.md](DATA_IMPORT_SUMMARY.md)** | 📋 Full workflow overview | 15 min |

### **Skills & Modeling**

Learn how to work with DBT in Fabric Lakehouses:

| Document | Topic | Audience |
|---|---|---|
| **[dbt-lakehouse-setup](skills/dbt-lakehouse-setup/SKILL.md)** | Environment setup, authentication, IDE config | All |
| **[dbt-lakehouse-models](skills/dbt-lakehouse-models/SKILL.md)** | Modeling, testing, documentation, performance | Data Engineers |
| **[dbt-lakehouse-airflow](skills/dbt-lakehouse-airflow/SKILL.md)** | Orchestration, DAGs, error handling, monitoring | DevOps/MLOps |
| **[skills/INDEX.md](skills/INDEX.md)** | Master skill navigation | All |
| **[SKILLS_SUMMARY.md](SKILLS_SUMMARY.md)** | Comprehensive skill overview | All |

### **Lab Workflow**

| Document | Purpose |
|---|---|
| **[README.md](README.md)** | Complete lab walkthrough (official) |
| **[SETUP.md](SETUP.md)** | Environment setup |
| **[QUICKSTART.md](QUICKSTART.md)** | Lab quick reference |

---

## 🎯 Where Are You in Lab 04?

```
Lab 04: Sales Pipeline with dbt + Airflow
│
├─ Step 1: Create Lakehouse ✅ (Already done)
├─ Step 2: Load Data ← 👈 YOU ARE HERE
│          └─ Notebook: load_sales_lakehouse.ipynb
│          └─ Docs: QUICKSTART_LOAD_DATA.md, LOAD_SALES_INSTRUCTIONS.md
│
├─ Step 3: Confirm Data ← Next after loading
│          └─ Verify 5 customers, 5 products, 10 orders
│
├─ Step 4: Create dbt Job
├─ Step 5: Import dbt Project
├─ Step 6: Run dbt Build
├─ Step 7: Verify Transformation Results
├─ Step 8: Optional - Create Semantic Model (Direct Lake)
└─ Step 9: Optional - Setup Airflow Orchestration
```

---

## 📊 Data Being Loaded

The `load_sales_lakehouse.ipynb` notebook creates:

```
sales_lakehouse
└── seed
    ├── customers    5 rows   Customer dimension data
    ├── products     5 rows   Product dimension data
    └── orders      10 rows   Transaction fact data
```

**Data Size**: ~1 KB (sample data)  
**Time to Load**: 1-2 minutes in Fabric  
**Idempotent**: Yes, safe to run multiple times

---

## 🔄 Recommended Reading Order

### **Fast Track (3-5 minutes)**
1. Start: [QUICKSTART_LOAD_DATA.md](QUICKSTART_LOAD_DATA.md)
2. Execute the notebook in Fabric
3. Continue: [README.md](README.md) for Step 3

### **Complete Track (20-30 minutes)**
1. Start: [DATA_IMPORT_SUMMARY.md](DATA_IMPORT_SUMMARY.md) - understand the full workflow
2. Read: [LOAD_SALES_INSTRUCTIONS.md](LOAD_SALES_INSTRUCTIONS.md) - detailed steps
3. Execute the notebook
4. Explore: [dbt-lakehouse-models](skills/dbt-lakehouse-models/SKILL.md) - learn what comes next
5. Continue: [README.md](README.md) for Steps 4-7

### **Learning Track (1-2 hours)**
1. Read: [README.md](README.md) - full lab context
2. Read: [SETUP.md](SETUP.md) - environment preparation
3. Explore: All [skills](skills/) for comprehensive understanding
4. Read: [DATA_IMPORT_SUMMARY.md](DATA_IMPORT_SUMMARY.md) - data workflow
5. Execute: Load data using [LOAD_SALES_INSTRUCTIONS.md](LOAD_SALES_INSTRUCTIONS.md)
6. Continue: Steps 4-7 in [README.md](README.md)

---

## 📝 Document Descriptions

### **QUICKSTART_LOAD_DATA.md** (1.7 KB)
Minimal guide for running the notebook. Includes:
- 3-minute checklist
- Direct links to all resources
- Quick verification steps

**Best for**: People who just want to run it now

---

### **LOAD_SALES_INSTRUCTIONS.md** (7.4 KB)
Comprehensive step-by-step guide. Includes:
- Detailed prerequisites
- Complete sample data preview
- Explanation of all notebook cells
- Verification procedures with SQL queries
- Troubleshooting section
- Next steps for modeling

**Best for**: First-time execution, need detailed understanding

---

### **DATA_IMPORT_SUMMARY.md** (7.0 KB)
Big-picture workflow document. Includes:
- What data gets loaded and why
- Complete Lab 04 workflow diagram
- Technical specifications (Spark config, etc.)
- Idempotency notes
- FAQ section
- Context for phases after data load

**Best for**: Understanding the full context, planning next steps

---

### **dbt-lakehouse-setup** (651 lines)
GitHub Copilot skill covering:
- System and software prerequisites
- Python environment setup
- Fabric workspace and dbt authentication
- IDE configuration (VS Code, PyCharm)
- Troubleshooting common setup issues

**Best for**: Setting up your development environment

---

### **dbt-lakehouse-models** (830 lines)
GitHub Copilot skill covering:
- Data modeling fundamentals
- Table vs view materialization
- Testing strategies
- Documentation best practices
- Performance optimization on Lakehouse
- Common pitfalls and solutions

**Best for**: Building transformations after data load

---

### **dbt-lakehouse-airflow** (868 lines)
GitHub Copilot skill covering:
- DAG design for Fabric workflows
- Airflow operators and task dependencies
- Error handling and retry strategies
- Monitoring and alerting
- Production deployment patterns

**Best for**: Orchestrating dbt with Airflow (Step 9 optional)

---

## 🔗 Key Files

### Notebooks
- `notebooks/load_sales_lakehouse.ipynb` - Loads sample data

### Documentation
- `README.md` - Official lab walkthrough
- `QUICKSTART.md` - Lab quick reference
- `SETUP.md` - Environment setup
- `QUICKSTART_LOAD_DATA.md` - Data loading quick ref
- `LOAD_SALES_INSTRUCTIONS.md` - Detailed data loading guide
- `DATA_IMPORT_SUMMARY.md` - Complete workflow overview
- `SKILLS_SUMMARY.md` - Skill documentation index

### Skills
- `skills/dbt-lakehouse-setup/SKILL.md` - Setup skill
- `skills/dbt-lakehouse-models/SKILL.md` - Modeling skill
- `skills/dbt-lakehouse-airflow/SKILL.md` - Orchestration skill
- `skills/INDEX.md` - Skills navigation

### dbt Project
- `dbt_project.yml` - dbt configuration
- `models/` - dbt models
- `tests/` - dbt tests
- `seeds/` - Seed data configurations

### SQL
- `sql/verify_marts.sql` - Verification queries for Step 7

---

## ⏱️ Time Estimates

| Task | Time |
|---|---|
| Read QUICKSTART_LOAD_DATA.md | 3 min |
| Run notebook in Fabric | 2 min |
| Verify data loaded | 1 min |
| **Data loading total** | **6 min** |
| Read LOAD_SALES_INSTRUCTIONS.md | 10 min |
| Read DATA_IMPORT_SUMMARY.md | 10 min |
| Explore dbt-lakehouse-models skill | 15 min |
| **Full understanding total** | **~45 min** |
| Complete Steps 4-7 (dbt models) | 30-60 min |
| Complete Step 8 (optional, semantic model) | 20-30 min |
| Complete Step 9 (optional, Airflow) | 30-45 min |
| **Full lab total** | **2-3 hours** |

---

## 🎓 Learning Outcomes

After completing this lab, you will understand:

✅ **Data Loading**
- How to load sample data into Fabric Lakehouses
- Idempotent data operations (MERGE INTO)
- Data validation and verification

✅ **dbt on Fabric**
- Native dbt Jobs in Fabric
- Lakehouse adapter configuration
- Model materialization strategies
- Testing and documentation

✅ **Data Transformation**
- Staging layer design
- Dimensional modeling
- Fact and dimension relationships

✅ **Optional: Semantic Modeling**
- Direct Lake models
- Relationships and measures
- DAX queries

✅ **Optional: Orchestration**
- Airflow DAG design
- Task dependencies
- Error handling and monitoring

---

## ❓ Getting Help

| Question | Where to Look |
|---|---|
| "How do I run the notebook?" | [QUICKSTART_LOAD_DATA.md](QUICKSTART_LOAD_DATA.md) |
| "What data gets loaded?" | [LOAD_SALES_INSTRUCTIONS.md](LOAD_SALES_INSTRUCTIONS.md#-sample-data-loaded) |
| "What if the notebook fails?" | [LOAD_SALES_INSTRUCTIONS.md](LOAD_SALES_INSTRUCTIONS.md#-troubleshooting) |
| "How does dbt work on Lakehouse?" | [dbt-lakehouse-models](skills/dbt-lakehouse-models/SKILL.md) |
| "How do I set up my environment?" | [dbt-lakehouse-setup](skills/dbt-lakehouse-setup/SKILL.md) |
| "How do I schedule dbt with Airflow?" | [dbt-lakehouse-airflow](skills/dbt-lakehouse-airflow/SKILL.md) |
| "What's the full workflow?" | [DATA_IMPORT_SUMMARY.md](DATA_IMPORT_SUMMARY.md) |
| "What's the official lab walkthrough?" | [README.md](README.md) |

---

## 📌 Next Steps

After loading the data:

1. ✅ Verify data was loaded (Step 3 in README)
2. 📖 Read [dbt-lakehouse-models](skills/dbt-lakehouse-models/SKILL.md) skill
3. 🏗️ Create a native dbt Job (Step 4 in README)
4. 📦 Import the dbt project (Step 5 in README)
5. ▶️ Run dbt Build (Step 6 in README)
6. ✔️ Verify transformation results (Step 7 in README)

---

**Last Updated**: 2024-12-11  
**Status**: ✅ Ready to execute  
**Repository**: MvanderPut/agentic-data-bootcamp  
**Lab**: 04-dbt-airflow
