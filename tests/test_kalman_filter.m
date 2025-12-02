% ========================================================================
% 测试脚本：test_kalman_filter.m
% 功能描述：卡尔曼滤波器单元测试套件
% ========================================================================
%
% 本脚本对卡尔曼滤波器的各个核心模块进行单元测试，验证功能正确性。
%
% 测试覆盖：
%   1. kalman_filter_init - 初始化功能测试
%   2. kalman_filter_predict - 预测步骤测试
%   3. kalman_filter_update - 更新步骤测试
%   4. 完整滤波循环测试
%   5. 边界条件测试
%
% 使用方法：
%   在MATLAB命令窗口运行：>> test_kalman_filter
%
% ========================================================================
% 作者：MICU System
% 版本：v1.0
% 日期：2025-12-02
% ========================================================================

function test_kalman_filter()
    fprintf('========================================\n');
    fprintf('  卡尔曼滤波器单元测试套件\n');
    fprintf('========================================\n\n');

    % 测试计数器
    total_tests = 0;
    passed_tests = 0;

    % 测试1：初始化功能
    [pass, total] = test_initialization();
    passed_tests = passed_tests + pass;
    total_tests = total_tests + total;

    % 测试2：预测步骤
    [pass, total] = test_predict();
    passed_tests = passed_tests + pass;
    total_tests = total_tests + total;

    % 测试3：更新步骤
    [pass, total] = test_update();
    passed_tests = passed_tests + pass;
    total_tests = total_tests + total;

    % 测试4：完整滤波循环
    [pass, total] = test_full_cycle();
    passed_tests = passed_tests + pass;
    total_tests = total_tests + total;

    % 测试5：边界条件
    [pass, total] = test_edge_cases();
    passed_tests = passed_tests + pass;
    total_tests = total_tests + total;

    % 输出总结
    fprintf('\n========================================\n');
    fprintf('  测试总结\n');
    fprintf('========================================\n');
    fprintf('  总测试数:   %d\n', total_tests);
    fprintf('  通过测试:   %d\n', passed_tests);
    fprintf('  失败测试:   %d\n', total_tests - passed_tests);
    fprintf('  通过率:     %.1f%%\n', passed_tests / total_tests * 100);

    if passed_tests == total_tests
        fprintf('\n  ✅ 所有测试通过！\n');
    else
        fprintf('\n  ❌ 部分测试失败，请检查代码。\n');
    end
    fprintf('========================================\n');
end

% ========================================================================
% 测试1：初始化功能测试
% ========================================================================
function [passed, total] = test_initialization()
    fprintf('【测试1】初始化功能测试\n');
    fprintf('--------------------------------------------------\n');

    passed = 0;
    total = 0;

    % 测试1.1：标准初始化（2D状态，1D观测）
    try
        total = total + 1;
        F = [1 0.1; 0 1];
        H = [1 0];
        Q = [0.01 0; 0 0.01];
        R = 0.1;
        x0 = [0; 0];
        P0 = eye(2) * 100;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);

        % 验证结构体字段
        assert(isstruct(kf), '返回值应为结构体');
        assert(isfield(kf, 'F'), '缺少字段F');
        assert(isfield(kf, 'H'), '缺少字段H');
        assert(isfield(kf, 'Q'), '缺少字段Q');
        assert(isfield(kf, 'R'), '缺少字段R');
        assert(isfield(kf, 'x_post'), '缺少字段x_post');
        assert(isfield(kf, 'P_post'), '缺少字段P_post');
        assert(isfield(kf, 'n'), '缺少字段n');
        assert(isfield(kf, 'm'), '缺少字段m');

        % 验证维度
        assert(kf.n == 2, 'n应该为2');
        assert(kf.m == 1, 'm应该为1');
        assert(all(size(kf.F) == [2, 2]), 'F维度错误');
        assert(all(size(kf.H) == [1, 2]), 'H维度错误');

        % 验证初始值
        assert(norm(kf.x_post - x0) < 1e-10, 'x_post初始值错误');
        assert(norm(kf.P_post - P0) < 1e-10, 'P_post初始值错误');

        fprintf('  ✅ 测试1.1通过：标准2D初始化\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试1.1失败：%s\n', ME.message);
    end

    % 测试1.2：1D初始化（标量系统）
    try
        total = total + 1;
        F = 1;
        H = 1;
        Q = 0.01;
        R = 0.1;
        x0 = 0;
        P0 = 1;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);

        assert(kf.n == 1, 'n应该为1');
        assert(kf.m == 1, 'm应该为1');
        assert(kf.x_post == x0, 'x_post初始值错误');

        fprintf('  ✅ 测试1.2通过：1D标量系统初始化\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试1.2失败：%s\n', ME.message);
    end

    % 测试1.3：参数验证（应该抛出错误）
    try
        total = total + 1;
        % 故意使用不匹配的维度
        F = [1 0.1; 0 1];  % 2×2
        H = [1 0 0];       % 1×3（错误！）
        Q = eye(2) * 0.01;
        R = 0.1;
        x0 = [0; 0];
        P0 = eye(2);

        try
            kf = kalman_filter_init(F, H, Q, R, x0, P0);
            % 如果没有抛出错误，测试失败
            fprintf('  ❌ 测试1.3失败：应该检测到维度不匹配\n');
        catch
            % 正确抛出错误
            fprintf('  ✅ 测试1.3通过：正确检测维度不匹配\n');
            passed = passed + 1;
        end
    catch ME
        fprintf('  ❌ 测试1.3失败：%s\n', ME.message);
    end

    fprintf('\n');
end

% ========================================================================
% 测试2：预测步骤测试
% ========================================================================
function [passed, total] = test_predict()
    fprintf('【测试2】预测步骤测试\n');
    fprintf('--------------------------------------------------\n');

    passed = 0;
    total = 0;

    % 测试2.1：基本预测功能
    try
        total = total + 1;
        % 初始化滤波器
        F = [1 0.1; 0 1];
        H = [1 0];
        Q = [0.01 0; 0 0.01];
        R = 0.1;
        x0 = [1; 0.5];  % 初始位置1，速度0.5
        P0 = eye(2);

        kf = kalman_filter_init(F, H, Q, R, x0, P0);

        % 执行预测
        kf = kalman_filter_predict(kf);

        % 验证预测值
        expected_x_pred = F * x0;  % [1 + 0.1*0.5; 0.5] = [1.05; 0.5]
        assert(norm(kf.x_pred - expected_x_pred) < 1e-10, 'x_pred计算错误');

        % 验证协方差
        expected_P_pred = F * P0 * F' + Q;
        assert(norm(kf.P_pred - expected_P_pred) < 1e-10, 'P_pred计算错误');

        fprintf('  ✅ 测试2.1通过：基本预测功能\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试2.1失败：%s\n', ME.message);
    end

    % 测试2.2：P_pred应该大于P_post
    try
        total = total + 1;
        F = 1;
        H = 1;
        Q = 0.1;  % 非零过程噪声
        R = 0.1;
        x0 = 0;
        P0 = 1;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);
        P_before = kf.P_post;

        kf = kalman_filter_predict(kf);
        P_after = kf.P_pred;

        % P_pred应该 > P_post（加了Q）
        assert(P_after > P_before, 'P_pred应该大于P_post');

        fprintf('  ✅ 测试2.2通过：P_pred > P_post（不确定性增加）\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试2.2失败：%s\n', ME.message);
    end

    fprintf('\n');
end

% ========================================================================
% 测试3：更新步骤测试
% ========================================================================
function [passed, total] = test_update()
    fprintf('【测试3】更新步骤测试\n');
    fprintf('--------------------------------------------------\n');

    passed = 0;
    total = 0;

    % 测试3.1：基本更新功能
    try
        total = total + 1;
        % 简单1D系统
        F = 1;
        H = 1;
        Q = 0.01;
        R = 0.1;
        x0 = 0;
        P0 = 1;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);
        kf = kalman_filter_predict(kf);

        % 给定观测
        z = 1.5;
        kf = kalman_filter_update(kf, z);

        % 验证x_post应该在x_pred和z之间（加权平均）
        assert(kf.x_post > kf.x_pred && kf.x_post < z, ...
               'x_post应该在x_pred和z之间');

        % 验证卡尔曼增益已计算
        assert(isfield(kf, 'K'), '缺少字段K');
        assert(kf.K >= 0 && kf.K <= 1, 'K应该在[0,1]范围（1D情况）');

        fprintf('  ✅ 测试3.1通过：基本更新功能\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试3.1失败：%s\n', ME.message);
    end

    % 测试3.2：P_post应该小于P_pred
    try
        total = total + 1;
        F = 1;
        H = 1;
        Q = 0.1;
        R = 0.1;
        x0 = 0;
        P0 = 1;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);
        kf = kalman_filter_predict(kf);

        P_before = kf.P_pred;
        kf = kalman_filter_update(kf, 1.0);
        P_after = kf.P_post;

        % P_post应该 < P_pred（融合观测降低不确定性）
        assert(P_after < P_before, 'P_post应该小于P_pred');

        fprintf('  ✅ 测试3.2通过：P_post < P_pred（不确定性降低）\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试3.2失败：%s\n', ME.message);
    end

    % 测试3.3：创新计算（innovation = z - H*x_pred）
    try
        total = total + 1;
        F = 1;
        H = 1;
        Q = 0.01;
        R = 0.1;
        x0 = 0;
        P0 = 1;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);
        kf = kalman_filter_predict(kf);

        x_pred_before = kf.x_pred;
        z = 2.0;
        expected_innovation = z - H * x_pred_before;

        kf = kalman_filter_update(kf, z);

        % 验证x_post = x_pred + K * innovation
        actual_correction = kf.x_post - x_pred_before;
        expected_correction = kf.K * expected_innovation;
        assert(abs(actual_correction - expected_correction) < 1e-10, ...
               '创新计算错误');

        fprintf('  ✅ 测试3.3通过：创新计算正确\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试3.3失败：%s\n', ME.message);
    end

    fprintf('\n');
end

% ========================================================================
% 测试4：完整滤波循环测试
% ========================================================================
function [passed, total] = test_full_cycle()
    fprintf('【测试4】完整滤波循环测试\n');
    fprintf('--------------------------------------------------\n');

    passed = 0;
    total = 0;

    % 测试4.1：简单信号滤波
    try
        total = total + 1;
        % 生成真实信号和噪声观测
        N = 100;
        x_true = sin((0:N-1) * 0.1)';
        noise = randn(N, 1) * 0.3;
        z = x_true + noise;

        % 初始化滤波器
        F = 1;
        H = 1;
        Q = 0.01;
        R = 0.3^2;
        x0 = 0;
        P0 = 1;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);

        % 运行滤波
        x_est = zeros(N, 1);
        for k = 1:N
            kf = kalman_filter_predict(kf);
            kf = kalman_filter_update(kf, z(k));
            x_est(k) = kf.x_post;
        end

        % 验证滤波效果
        rmse_noisy = sqrt(mean((z - x_true).^2));
        rmse_filtered = sqrt(mean((x_est - x_true).^2));

        assert(rmse_filtered < rmse_noisy, '滤波后RMSE应该小于观测RMSE');
        assert(rmse_filtered < 0.2, '滤波后RMSE应该足够小');

        fprintf('  ✅ 测试4.1通过：完整滤波循环（RMSE从%.4f降至%.4f）\n', ...
                rmse_noisy, rmse_filtered);
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试4.1失败：%s\n', ME.message);
    end

    fprintf('\n');
end

% ========================================================================
% 测试5：边界条件测试
% ========================================================================
function [passed, total] = test_edge_cases()
    fprintf('【测试5】边界条件测试\n');
    fprintf('--------------------------------------------------\n');

    passed = 0;
    total = 0;

    % 测试5.1：Q=0（无过程噪声）
    try
        total = total + 1;
        F = 1;
        H = 1;
        Q = 0;  % 无过程噪声
        R = 0.1;
        x0 = 0;
        P0 = 1;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);
        kf = kalman_filter_predict(kf);

        % P_pred应该等于F*P_post*F'（因为Q=0）
        expected_P = F * P0 * F';
        assert(abs(kf.P_pred - expected_P) < 1e-10, 'Q=0时P_pred计算错误');

        fprintf('  ✅ 测试5.1通过：Q=0边界条件\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试5.1失败：%s\n', ME.message);
    end

    % 测试5.2：R很小（高精度观测）
    try
        total = total + 1;
        F = 1;
        H = 1;
        Q = 0.1;
        R = 0.001;  % 非常小的R，信任观测
        x0 = 0;
        P0 = 1;

        kf = kalman_filter_init(F, H, Q, R, x0, P0);
        kf = kalman_filter_predict(kf);

        z = 5.0;
        kf = kalman_filter_update(kf, z);

        % K应该接近1（完全信任观测）
        assert(kf.K > 0.9, 'R很小时K应该接近1');

        % x_post应该接近z
        assert(abs(kf.x_post - z) < 0.1, 'R很小时x_post应该接近z');

        fprintf('  ✅ 测试5.2通过：R很小（高精度观测）\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试5.2失败：%s\n', ME.message);
    end

    % 测试5.3：R很大（低精度观测）
    try
        total = total + 1;
        F = 1;
        H = 1;
        Q = 0.01;
        R = 100;  % 非常大的R，不信任观测
        x0 = 1;
        P0 = 0.1;  % 小的P0，信任初始估计

        kf = kalman_filter_init(F, H, Q, R, x0, P0);
        kf = kalman_filter_predict(kf);

        z = 10.0;  % 与预测差距很大的观测
        kf = kalman_filter_update(kf, z);

        % K应该接近0（不信任观测）
        assert(kf.K < 0.1, 'R很大时K应该接近0');

        % x_post应该接近x_pred（忽略观测）
        assert(abs(kf.x_post - kf.x_pred) < 1, 'R很大时x_post应该接近x_pred');

        fprintf('  ✅ 测试5.3通过：R很大（低精度观测）\n');
        passed = passed + 1;
    catch ME
        fprintf('  ❌ 测试5.3失败：%s\n', ME.message);
    end

    fprintf('\n');
end
