# XVI Robotics 招聘岗位 / Open Positions

我们正在构建通用人形机器人基座模型（Humanoid Foundation Model），探索能力如何随真实机器人数据、模型规模和训练计算持续提升，实现真正的具身智能 Scaling Law。

我们寻找真正热爱智能、机器人和工程创造的人。相比学历、履历长度或标准答案，我们更关注你做过什么、解决过什么困难问题，以及你能否快速学习并将想法变成真实运行的系统。

以下岗位均为全职岗位。

## 1. RSI 研究员 / RSI Researcher（Recursive Self-Improvement）

### 岗位使命

通过 Recursive Self-Improvement 加速 Humanoid Foundation Model 的研发，让 AI 系统持续提升人形机器人基座模型的研究效率、实验质量和技术迭代速度。

### 你将负责

- 研究并构建面向 Humanoid Foundation Model 研发的 Recursive Self-Improvement 系统。
- 让 Agent 提出假设、阅读代码和论文、设计并执行实验、分析结果并迭代方案。
- 建设研究过程中的记忆、反馈、评测、反思和自我改进机制。
- 将研究人员的经验沉淀为可复用的工具、工作流和训练数据。

### 我们希望你

- 对智能自我改进、Agent、自动化研究或 AI Scientist 有强烈兴趣，并希望将其用于人形机器人基座模型研发。
- 熟悉 LLM、Agent、强化学习、搜索、评测或程序合成中的一个或多个方向。
- 能独立完成从研究假设、原型开发到实验验证的完整过程，有很强的代码能力和快速实验能力。

## 2. Agent Infra 全栈工程师 / Agent Infra Full-Stack Engineer（MetaBot）

### 岗位使命

以 MetaBot 为核心构建 Agent Infra，作为自进化组织的基础设施，让 Agent 深度参与研发、业务和组织的每一个环节，驱动整个组织的自我进化。

### 你将负责

- 负责 MetaBot 的前端、后端、App、产品体验和系统架构开发。
- 构建 Agent Harness：上下文管理、任务编排、工具调用、执行循环、状态管理、权限控制和结果交付。
- 建设多 Agent 协作、长时间任务、异步执行、定时任务、消息总线和跨设备协作等 Agent Infra 核心能力。
- 将 Agent Infra 接入模型训练、实验管理、数据处理、公司业务和机器人研发工作流，支撑组织的持续自我进化。

### 我们希望你

- 能独立完成前端、后端和 App 开发，并对完整产品结果负责。
- 熟悉 TypeScript、React、Python、Go、Rust 等技术栈中的一种或多种，理解分布式系统、任务队列、数据库和部署运维。
- 使用过或深入研究过 Agent Harness、Tool Calling、MCP，或 Agent 的进程、会话、工具与环境集成。
- 既能深入底层系统解决稳定性问题，也能从用户视角打磨交互体验。
- 对 Agent 如何成为自进化组织的基础设施有自己的判断。

## 3. VLA 全栈研究员 / VLA Full-Stack Researcher

### 岗位使命

负责通用人形机器人基座模型的 VLA 全链路研究，让机器人完成导航、灵巧手操作、移动操作（Loco-manipulation）等多种真实任务，并让模型能力随数据、模型规模和训练计算持续增长。

### 你将负责

- 负责 VLA 的数据构建、Pre-training、Post-training 和评测。
- 研究人形机器人导航、灵巧手操作和移动操作（Loco-manipulation），建设统一导航、灵巧操作和移动操作的通用 VLA 模型。
- 研究和优化 VLA 模型架构，探索 Linear Attention、KDA 等高效序列建模方法，提升模型对长时序任务和复杂动作序列的建模与推理能力。
- 建设多模态和机器人数据的清洗、配比、标注、合成与质量评估流程。
- 提升模型在跨任务、跨场景、跨本体和长时程任务中的泛化能力。
- 研究 VLA 之上的顶层 Agent，负责任务分解、高层规划与长时程任务决策。
- 将模型部署到真实人形机器人，并根据真机结果持续迭代。

### 我们希望你

- 深入理解 Transformer、VLM、VLA 或多模态生成模型。
- 在导航、灵巧手操作、Loco-manipulation、机器人学习或具身智能中的一个或多个方向有研究或工程经验；无需同时精通所有方向，欢迎在一个方向有深度并愿意拓展到完整链路。
- 至少完整参与过一次较大规模模型训练，熟悉 Pre-training、Post-training、RL 中至少一个方向。
- 能够分析训练曲线、数据问题、模型退化、推理瓶颈和评测偏差，有很强的工程实现和实验能力。

## 4. AI Infra 全栈工程师 / AI Infra Full-Stack Engineer（训练与推理 / Training & Inference）

### 岗位使命

建设高性能、高可靠、可扩展的模型训练和推理基础设施，让训练更快、推理延迟更低、算力利用率更高，并显著缩短从实验到真机验证的周期。

### 你将负责

- 建设 VLM/VLA 的分布式训练、Post-training 和 RL 基础设施。
- 优化训练吞吐、显存利用率、通信效率和计算资源利用率，负责并行策略、Checkpoint、容错恢复和任务调度。
- 优化模型推理，包括 Serving、Batching、KV Cache、量化、编译和 Kernel 优化。
- 建设从实验提交、资源调度、指标监控到模型产物管理的完整研发平台。
- 优化模型在服务器和机器人端的部署效率、稳定性和延迟。

### 我们希望你

- 熟悉 PyTorch、CUDA、Triton、NCCL 或相关训练与推理系统。
- 理解数据并行、张量并行、流水线并行、序列并行或专家并行中的一种或多种。
- 能够使用 Profiling 工具定位系统瓶颈，并通过实验验证优化效果。
- 熟悉 Linux、容器、集群调度、分布式存储和可观测性系统，对系统性能敏感，愿意深入框架、Runtime 和 Kernel 解决问题。

## 5. 人形机器人运控工程师/研究员 / Humanoid Control Engineer/Researcher

### 岗位使命

构建人形机器人的“运动小脑”：研发类似 SONIC 的通用全身运动模型，将任务目标、机器人状态和运动指令转化为连续、协调、可在真机执行的全身动作。

### 你将负责

- 研发类似 SONIC 的通用全身运动模型，基于强化学习学习可复用、可组合、可迁移的全身运动技能。
- 研究 Motion Tracking、运动技能表示、动作生成、运动重定向、状态估计和 Sim-to-real。
- 探索运动小脑与 VLA、高层任务规划及机器人实时执行系统之间的接口。
- 参与真实人形机器人的遥操作系统和遥操数据采集，建立高质量的行为数据闭环。
- 完成从仿真、强化学习策略训练到真实硬件部署的完整闭环，处理接触、摩擦、时延、噪声、模型误差和硬件约束等真实问题。

### 我们希望你

- 熟悉强化学习、Whole-body Control、Motion Tracking、Motion Retargeting、运动技能学习或 Sim-to-real 中的一种或多种。
- 有使用强化学习训练人形机器人全身运动策略的经验，理解奖励设计、Domain Randomization 和真机迁移。
- 熟悉机器人运动学、动力学和状态估计，具备扎实的 C++、Python 和 Linux 工程能力。
- 有真实机器人调试经验，能够独立定位软硬件链路中的问题；有遥操作或遥操数据行为学习经验者优先。

## 6. 人形机器人造梦师 / Humanoid Dream Architect（仿真与合成数据）

### 岗位使命

为人形机器人构建“梦境”：用 Vibe Coding 和 Agentic Workflow 构建 GTA 级别的高保真仿真城市与合成数据管线，让机器人模型在梦中持续学习、快速成长。

### 你将负责

- 用 Agent 构建城市级高保真仿真环境——建筑、街道、光照、天气、行人与动态交互元素，达到 GTA 级的规模与真实感，且完全可物理交互，让人形机器人能够在其中真实执行任务。
- 设计并构建高效的合成数据 Agentic Workflow，让场景生成、数据采集、筛选与评估全自动运转。
- 建设数据质量与真实感评估体系，确保合成数据真正提升模型能力。
- 与 VLA 和运控团队协作，定义数据规格与接口，打通从仿真到真机的数据链路。

### 我们希望你

- 有极强的 Agent Engineering / Vibe Coding 能力，善于用 Agent 构建高效的 Agentic Workflow，把复杂流程做成稳定可靠的自动化系统。
- 熟悉 Isaac Sim/Lab、MuJoCo 等物理仿真工具链者优先，能构建完全可物理交互的机器人仿真场景尤佳。
- 熟悉 3DGS（3D Gaussian Splatting）等场景重建与渲染技术者优先。
- 有游戏 3D 建模、技术美术（TA）、程序化生成（PCG / Houdini）或游戏引擎（Unity/Unreal）开发经验者优先。
- 有仿真环境、数字资产管线或大规模场景生成的实际构建经验。
- 理解机器人模型训练的数据需求，能与模型团队高效协作。

---

# XVI Robotics — Open Positions

We are building a Humanoid Foundation Model, exploring how capability scales with real-world robot data, model size, and training compute — toward a true Scaling Law for embodied intelligence.

We are looking for people who genuinely love intelligence, robotics, and engineering. More than degrees, resume length, or standard answers, we care about what you have built, what hard problems you have solved, and how fast you can learn and turn ideas into real, working systems.

All positions are full-time.

## 1. RSI Researcher (Recursive Self-Improvement)

### Mission

Accelerate Humanoid Foundation Model R&D through Recursive Self-Improvement — AI systems that continuously improve the research efficiency, experiment quality, and iteration speed of our humanoid foundation model.

### What You'll Do

- Research and build Recursive Self-Improvement systems for Humanoid Foundation Model R&D.
- Enable agents to form hypotheses, read code and papers, design and run experiments, analyze results, and iterate.
- Build memory, feedback, evaluation, reflection, and self-improvement mechanisms for the research process.
- Distill researchers' expertise into reusable tools, workflows, and training data.

### What We're Looking For

- Strong interest in self-improving intelligence, agents, automated research, or AI Scientists — and a desire to apply them to humanoid foundation model R&D.
- Familiarity with one or more of: LLMs, agents, reinforcement learning, search, evaluation, or program synthesis.
- Ability to independently drive the full loop from research hypothesis to prototyping to experimental validation, with strong coding and rapid experimentation skills.

## 2. Agent Infra Full-Stack Engineer (MetaBot)

### Mission

Build Agent Infra centered on MetaBot as the infrastructure of a self-evolving organization — embedding agents deeply into every part of R&D, business, and operations to drive the organization's continuous self-evolution.

### What You'll Do

- Own MetaBot's frontend, backend, apps, product experience, and system architecture.
- Build the Agent Harness: context management, task orchestration, tool calling, execution loops, state management, permission control, and result delivery.
- Build core Agent Infra capabilities: multi-agent collaboration, long-running tasks, async execution, scheduled tasks, message bus, and cross-device collaboration.
- Integrate Agent Infra into model training, experiment management, data processing, company operations, and robotics R&D workflows to support the organization's continuous self-evolution.

### What We're Looking For

- Able to independently ship frontend, backend, and apps — and take ownership of the complete product outcome.
- Proficient in one or more of TypeScript, React, Python, Go, or Rust; solid understanding of distributed systems, task queues, databases, and deployment/ops.
- Hands-on experience or deep familiarity with Agent Harnesses, tool calling, MCP, or agent process/session/tool/environment integration.
- Comfortable diving into low-level systems to fix stability issues, while also polishing interaction from a user's perspective.
- Your own conviction about how agents become the infrastructure of a self-evolving organization.

## 3. VLA Full-Stack Researcher

### Mission

Own the full-stack VLA research for our general-purpose Humanoid Foundation Model — enabling robots to perform real-world tasks across navigation, dexterous manipulation, and loco-manipulation, with capability that keeps scaling with data, model size, and training compute.

### What You'll Do

- Own VLA data construction, pre-training, post-training, and evaluation.
- Research humanoid navigation, dexterous manipulation, and loco-manipulation — building a single general VLA model that unifies all three.
- Research and optimize VLA architectures, exploring efficient sequence modeling methods such as Linear Attention and KDA to improve modeling and reasoning over long-horizon tasks and complex action sequences.
- Build pipelines for cleaning, mixing, annotating, synthesizing, and quality-assessing multimodal and robot data.
- Improve generalization across tasks, scenes, embodiments, and long-horizon tasks.
- Research the top-level agent above the VLA — task decomposition, high-level planning, and long-horizon decision-making.
- Deploy models on real humanoid robots and iterate continuously based on real-world results.

### What We're Looking For

- Deep understanding of Transformers, VLMs, VLAs, or multimodal generative models.
- Research or engineering experience in one or more of: navigation, dexterous manipulation, loco-manipulation, robot learning, or embodied AI. You don't need to master every direction — depth in one, plus willingness to expand across the full stack, is welcome.
- Full-cycle participation in at least one large-scale model training run; familiar with at least one of pre-training, post-training, or RL.
- Able to analyze training curves, data issues, model degradation, inference bottlenecks, and evaluation bias — with strong engineering and experimental skills.

## 4. AI Infra Full-Stack Engineer (Training & Inference)

### Mission

Build high-performance, reliable, and scalable training and inference infrastructure — faster training, lower inference latency, higher compute utilization, and a much shorter cycle from experiment to real-robot validation.

### What You'll Do

- Build distributed training, post-training, and RL infrastructure for VLM/VLA models.
- Optimize training throughput, memory usage, communication efficiency, and resource utilization; own parallelism strategies, checkpointing, fault tolerance, and job scheduling.
- Optimize model inference: serving, batching, KV cache, quantization, compilation, and kernel optimization.
- Build the end-to-end R&D platform: experiment submission, resource scheduling, metrics monitoring, and model artifact management.
- Optimize deployment efficiency, stability, and latency on both servers and robots.

### What We're Looking For

- Familiar with PyTorch, CUDA, Triton, NCCL, or related training/inference systems.
- Understanding of one or more parallelism strategies: data, tensor, pipeline, sequence, or expert parallelism.
- Able to locate system bottlenecks with profiling tools and validate optimizations experimentally.
- Familiar with Linux, containers, cluster scheduling, distributed storage, and observability; performance-sensitive and willing to go deep into frameworks, runtimes, and kernels.

## 5. Humanoid Control Engineer/Researcher

### Mission

Build the humanoid's "motor cerebellum": develop a SONIC-like general whole-body motion model that turns task goals, robot states, and motion commands into continuous, coordinated, whole-body actions executable on real hardware.

### What You'll Do

- Develop a SONIC-like general whole-body motion model, learning reusable, composable, and transferable whole-body skills via reinforcement learning.
- Research motion tracking, motor skill representation, motion generation, motion retargeting, state estimation, and sim-to-real.
- Explore the interfaces between the motor cerebellum and VLA models, high-level task planning, and real-time execution systems.
- Contribute to teleoperation systems and teleop data collection on real humanoids, building a high-quality behavioral data loop.
- Own the full loop from simulation and RL policy training to real-hardware deployment, handling contact, friction, latency, noise, model error, and hardware constraints.

### What We're Looking For

- Familiar with one or more of: reinforcement learning, whole-body control, motion tracking, motion retargeting, motor skill learning, or sim-to-real.
- Experience training humanoid whole-body motion policies with RL; understanding of reward design, domain randomization, and real-robot transfer.
- Solid grasp of robot kinematics, dynamics, and state estimation, with strong C++, Python, and Linux engineering skills.
- Hands-on debugging experience on real robots, able to independently diagnose issues across the hardware-software stack; teleoperation or teleop-data behavior learning experience is a plus.

## 6. Humanoid Dream Architect (Simulation & Synthetic Data)

### Mission

Build dreams for humanoid robots: use vibe coding and agentic workflows to build GTA-scale, high-fidelity simulated cities and synthetic data pipelines — so robot models keep learning and growing in their dreams.

### What You'll Do

- Use agents to build city-scale, high-fidelity simulation environments — buildings, streets, lighting, weather, pedestrians, and dynamic interactive elements — at GTA-level scale and realism, fully physically interactive so humanoid robots can actually operate in them.
- Design and build efficient agentic workflows for synthetic data, fully automating scene generation, data collection, filtering, and assessment.
- Build data quality and realism assessment systems to ensure synthetic data genuinely improves model capability.
- Work with the VLA and control teams to define data specs and interfaces, connecting the pipeline from simulation to real robots.

### What We're Looking For

- Exceptional agent engineering / vibe coding ability — skilled at building efficient agentic workflows, turning complex pipelines into stable, reliable automated systems with agents.
- Familiarity with physics simulation toolchains such as Isaac Sim/Lab or MuJoCo is a strong plus — especially experience building fully physically interactive simulation scenes for robots.
- Familiarity with 3DGS (3D Gaussian Splatting) or related scene reconstruction and rendering techniques is a plus.
- Experience in game 3D modeling, technical art (TA), procedural generation (PCG / Houdini), or game engine development (Unity/Unreal) is a plus.
- Hands-on experience building simulation environments, digital asset pipelines, or large-scale scene generation.
- Understanding of the data needs of robot model training; able to collaborate effectively with model teams.
