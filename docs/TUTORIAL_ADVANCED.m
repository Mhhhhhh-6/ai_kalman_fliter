# 卡尔曼滤波器进阶教程

本教程深入讲解卡尔曼滤波器的数学原理、参数调优技巧和问题排查方法。

---

## 目录

1. [数学原理详解](#数学原理详解)
2. [参数调优实战](#参数调优实战)
3. [常见问题排查](#常见问题排查)
4. [扩展阅读](#扩展阅读)

---

## 数学原理详解

### 1. 从贝叶斯推断到卡尔曼滤波

#### 贝叶斯公式

卡尔曼滤波本质上是递归贝叶斯估计：

```
p(x_k | z_1:k) = p(z_k | x_k) * p(x_k | z_1:k-1) / p(z_k | z_1:k-1)
```

用文字表达：
```
后验 ∝ 似然 × 先验
```

#### 高斯假设

卡尔曼滤波的关键假设：
1. 初始状态服从高斯分布：`x_0 ~ N(x̂_0, P_0)`
2. 过程噪声服从高斯分布：`w_k ~ N(0, Q)`
3. 观测噪声服从高斯分布：`v_k ~ N(0, R)`
4. 状态转移和观测都是线性的

在这些假设下：
- 先验分布：`p(x_k | z_1:k-1) ~ N(x̂_k|k-1, P_k|k-1)`
- 后验分布：`p(x_k | z_1:k) ~ N(x̂_k|k, P_k|k)`

卡尔曼滤波给出了后验分布的**解析解**（均值和协方差）。

### 2. 卡尔曼滤波五方程推导

#### 预测方程

**状态预测**：
```
x̂_k|k-1 = E[x_k | z_1:k-1]
        = E[F*x_k-1 + w_k-1 | z_1:k-1]
        = F * E[x_k-1 | z_1:k-1]    (因为E[w]=0)
        = F * x̂_k-1|k-1
```

**协方差预测**：
```
P_k|k-1 = Cov[x_k - x̂_k|k-1]
        = Cov[F*x_k-1 + w_k-1 - F*x̂_k-1|k-1]
        = F * Cov[x_k-1 - x̂_k-1|k-1] * F' + Cov[w_k-1]
        = F * P_k-1|k-1 * F' + Q
```

#### 更新方程

**卡尔曼增益**（最优权重推导）：

目标：最小化后验协方差的迹（总方差）
```
min tr(P_k|k) = min tr(Cov[x_k - x̂_k|k])
```

通过对K求导并令其为零，得到：
```
K_k = P_k|k-1 * H' * (H * P_k|k-1 * H' + R)^(-1)
```

这个K使得估计的方差最小，是"最优"的关键。

**状态更新**：
```
x̂_k|k = x̂_k|k-1 + K_k * (z_k - H * x̂_k|k-1)
```

其中`y_k = z_k - H * x̂_k|k-1`称为"创新"（innovation）。

**协方差更新**：
```
P_k|k = (I - K_k * H) * P_k|k-1
```

这是简化形式。更稳定的约瑟夫形式（Joseph form）：
```
P_k|k = (I - K*H) * P_k|k-1 * (I - K*H)' + K * R * K'
```

### 3. 为什么是"最优"

卡尔曼滤波在以下意义下是最优的：

1. **最小方差估计**：在所有线性无偏估计中，使估计误差方差最小
2. **最大后验估计**：在高斯假设下，等价于最大后验概率(MAP)估计
3. **最小均方误差**：最小化E[(x - x̂)²]

---

## 参数调优实战

### 策略1：从R开始

**步骤**：
1. 如果知道传感器精度σ，设R = σ²
2. 固定R，调整Q
3. 从小Q开始（如0.001），观察滤波效果
4. 逐渐增大Q，直到响应速度满意

**示例**：
```matlab
% 已知：传感器精度±0.5
R = 0.5^2;  % 固定

% 尝试不同的Q
Q_values = [0.001, 0.01, 0.1, 0.5];
for q = Q_values
    Q = q;
    kf = kalman_filter_init(F, H, Q, R, x0, P0);
    % 运行滤波并比较效果
end
```

### 策略2：通过信噪比调整

**经验公式**：
```
Q/R ≈ (预期信号变化率)² / (观测噪声方差)
```

**示例**：
- 信号在dt时间内变化约0.1
- 观测噪声标准差0.5
- 则 Q/R ≈ (0.1/dt)² / 0.5² = ...

### 策略3：观察创新序列

创新（innovation）应该：
1. 均值接近0（无系统偏差）
2. 标准差接近sqrt(S) = sqrt(H*P*H'+R)
3. 服从高斯分布

**诊断代码**：
```matlab
% 在滤波循环中记录创新
innovations = zeros(N, 1);
for k = 1:N
    kf = kalman_filter_predict(kf);
    innovations(k) = z(k) - kf.H * kf.x_pred;
    kf = kalman_filter_update(kf, z(k));
end

% 检查创新统计
fprintf('创新均值: %.4f (应接近0)\n', mean(innovations));
fprintf('创新标准差: %.4f\n', std(innovations));

% 绘制创新序列
figure;
subplot(2,1,1);
plot(innovations);
title('创新序列');

subplot(2,1,2);
histogram(innovations, 30, 'Normalization', 'pdf');
hold on;
x = linspace(min(innovations), max(innovations), 100);
plot(x, normpdf(x, 0, std(innovations)), 'r-', 'LineWidth', 2);
title('创新分布（应接近高斯）');
legend('实际', '理论高斯');
```

### 策略4：自适应Q估计

**方法**：根据创新序列动态调整Q

```matlab
% 简化的自适应方法
window_size = 50;  % 滑动窗口
innovation_history = [];

for k = 1:N
    kf = kalman_filter_predict(kf);

    % 计算创新
    innov = z(k) - kf.H * kf.x_pred;
    innovation_history = [innovation_history; innov];

    if length(innovation_history) > window_size
        innovation_history(1) = [];  % 保持窗口大小
    end

    % 根据创新方差调整Q
    if length(innovation_history) >= window_size
        innov_var = var(innovation_history);
        S_expected = kf.H * kf.P_pred * kf.H' + kf.R;
        if innov_var > 1.5 * S_expected  % 创新方差过大
            kf.Q = kf.Q * 1.1;  % 增大Q
        elseif innov_var < 0.7 * S_expected
            kf.Q = kf.Q * 0.9;  % 减小Q
        end
    end

    kf = kalman_filter_update(kf, z(k));
end
```

---

## 常见问题排查

### 问题1：滤波器发散

**症状**：
- P持续增大
- 估计误差越来越大
- 估计值偏离真实值

**可能原因**：
1. Q设置过大
2. 系统矩阵F不稳定（特征值>1）
3. P0设置不当
4. 模型与实际系统不匹配

**解决方法**：
```matlab
% 检查F的稳定性
eigenvalues = eig(F);
if any(abs(eigenvalues) > 1)
    warning('系统不稳定！特征值：%s', mat2str(eigenvalues));
end

% 减小Q
Q = Q * 0.1;

% 确保P不会无限增长（可选：设置上界）
max_P = 1000;
if kf.P_post > max_P
    kf.P_post = max_P;
end
```

### 问题2：响应太慢

**症状**：
- 滤波输出滞后于真实信号
- 无法跟踪快速变化

**可能原因**：
- Q太小（过度信任模型）
- R太大（不信任观测）

**解决方法**：
```matlab
% 增大Q，允许更快变化
Q = Q * 10;

% 或减小R，更信任观测
R = R * 0.5;
```

### 问题3：噪声抑制不足

**症状**：
- 滤波输出仍然很嘈杂
- 与观测值差异不大

**可能原因**：
- Q太大（不信任模型）
- R太小（过度信任观测）

**解决方法**：
```matlab
% 减小Q，平滑效果更强
Q = Q * 0.1;

% 或增大R，降低观测权重
R = R * 2;
```

### 问题4：估计存在系统偏差

**症状**：
- 估计值与真实值有固定偏差
- 误差不是随机的，而是系统性的

**可能原因**：
1. 模型不准确（F或H不对）
2. 初始状态x0偏差较大
3. 存在未建模的系统偏差

**解决方法**：
```matlab
% 方法1：重新设计模型
% 检查F和H是否正确描述了系统

% 方法2：增大Q，允许滤波器快速收敛到正确值
Q = Q * 5;

% 方法3：如果存在常数偏差，可以扩展状态向量
% 原始状态：[x]
% 扩展状态：[x; bias]
F_aug = [F, 0; 0, 1];  % bias保持不变
H_aug = [H, 1];         % 观测受bias影响
Q_aug = blkdiag(Q, bias_uncertainty);
```

### 问题5：协方差不一致

**症状**：
- 实际误差远大于P估计的不确定性
- 误差频繁超出3σ置信区间

**可能原因**：
- Q或R设置不准确（低估了噪声）
- 模型不匹配实际系统

**诊断方法**：
```matlab
% 计算归一化创新平方（Normalized Innovation Squared, NIS）
NIS = zeros(N, 1);
for k = 1:N
    kf = kalman_filter_predict(kf);
    innov = z(k) - kf.H * kf.x_pred;
    S = kf.H * kf.P_pred * kf.H' + kf.R;
    NIS(k) = innov' / S * innov;  % 应服从卡方分布
    kf = kalman_filter_update(kf, z(k));
end

% 检查NIS统计（对于1维观测，应该≈1）
fprintf('NIS均值: %.4f (理论值=1)\n', mean(NIS));
if mean(NIS) > 1.5
    warning('NIS过大，Q或R可能设置过小');
elseif mean(NIS) < 0.5
    warning('NIS过小，Q或R可能设置过大');
end
```

---

## 扩展阅读

### 1. 扩展卡尔曼滤波（EKF）

对于非线性系统：
```
x_k = f(x_k-1) + w_k-1  % 非线性状态方程
z_k = h(x_k) + v_k       % 非线性观测方程
```

**EKF方法**：
1. 在当前估计点局部线性化
2. 计算雅可比矩阵：
   ```
   F_k = ∂f/∂x |_(x̂_k-1|k-1)
   H_k = ∂h/∂x |_(x̂_k|k-1)
   ```
3. 使用标准卡尔曼滤波公式

**MATLAB示例**：
```matlab
% 非线性函数
f = @(x) [x(1) + x(2)*dt; x(2)];
h = @(x) x(1)^2;  % 非线性观测

% 雅可比矩阵
F_jacobian = @(x) [1, dt; 0, 1];
H_jacobian = @(x) [2*x(1), 0];

% 在EKF中使用
for k = 1:N
    % 预测（使用非线性函数）
    x_pred = f(kf.x_post);
    F_k = F_jacobian(kf.x_post);
    P_pred = F_k * kf.P_post * F_k' + Q;

    % 更新（使用非线性观测）
    z_pred = h(x_pred);
    H_k = H_jacobian(x_pred);
    % ... 标准更新公式
end
```

### 2. 无迹卡尔曼滤波（UKF）

UKF通过Sigma点采样来处理非线性，无需计算雅可比矩阵，精度通常优于EKF。

### 3. 粒子滤波（Particle Filter）

对于强非线性/非高斯系统，使用粒子滤波（基于蒙特卡洛采样）。

### 4. 推荐文献

1. **经典教程**：
   - Welch, G., & Bishop, G. (2006). "An Introduction to the Kalman Filter"
   - [下载链接](https://www.cs.unc.edu/~welch/media/pdf/kalman_intro.pdf)

2. **深入理论**：
   - Simon, D. (2006). "Optimal State Estimation: Kalman, H∞, and Nonlinear Approaches"

3. **在线资源**：
   - [Wikipedia: Kalman Filter](https://en.wikipedia.org/wiki/Kalman_filter)
   - [MATLAB Kalman Filter Example](https://www.mathworks.com/help/control/ug/kalman-filtering.html)

---

## 总结

卡尔曼滤波器是一个强大而优雅的算法：
- 理论基础：贝叶斯推断 + 高斯假设
- 核心优势：递归、最优、高效
- 调参关键：平衡Q和R
- 扩展方向：EKF、UKF、粒子滤波

**最佳实践**：
1. 先理解物理系统，设计准确的F和H
2. 根据传感器精度设置R
3. 通过实验调整Q
4. 监控创新序列验证滤波器一致性

祝您成为卡尔曼滤波专家！

---

**相关文档**：
- [API参考文档](API_REFERENCE.md)
- [基础教程](TUTORIAL_BASIC.md)
- [README](README.md)
