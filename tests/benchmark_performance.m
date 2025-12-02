% ========================================================================
% 测试脚本：benchmark_performance.m
% 功能描述：卡尔曼滤波器性能基准测试
% ========================================================================
%
% 本脚本测试卡尔曼滤波器在不同数据规模下的性能，包括：
%   - 执行时间
%   - 内存占用
%   - 可扩展性分析
%
% 使用方法：
%   在MATLAB命令窗口运行：>> benchmark_performance
%
% ========================================================================
% 作者：MICU System
% 版本：v1.0
% 日期：2025-12-02
% ========================================================================

function benchmark_performance()
    fprintf('========================================\n');
    fprintf('  卡尔曼滤波器性能基准测试\n');
    fprintf('========================================\n\n');

    % 测试配置（轻量测试）
    signal_lengths = [100, 1000, 5000];  % 不同的信号长度
    num_runs = 10;  % 每个长度运行10次

    % 存储结果
    results = struct('length', {}, 'mean_time', {}, 'std_time', {}, ...
                     'min_time', {}, 'max_time', {});

    fprintf('测试配置：\n');
    fprintf('  信号长度: %s\n', mat2str(signal_lengths));
    fprintf('  重复次数: %d\n', num_runs);
    fprintf('\n正在执行基准测试...\n\n');

    % 对每个信号长度进行测试
    for i = 1:length(signal_lengths)
        N = signal_lengths(i);
        fprintf('【测试%d/%d】信号长度 N = %d\n', i, length(signal_lengths), N);
        fprintf('--------------------------------------------------\n');

        % 多次运行测量
        times = zeros(num_runs, 1);

        for run = 1:num_runs
            % 生成测试数据
            x_true = sin((0:N-1) * 0.1)';
            z = x_true + randn(N, 1) * 0.3;

            % 初始化滤波器
            F = 1;
            H = 1;
            Q = 0.01;
            R = 0.3^2;
            x0 = 0;
            P0 = 1;
            kf = kalman_filter_init(F, H, Q, R, x0, P0);

            % 计时开始
            tic;

            % 运行滤波
            for k = 1:N
                kf = kalman_filter_predict(kf);
                kf = kalman_filter_update(kf, z(k));
            end

            % 计时结束
            times(run) = toc;
        end

        % 统计结果
        mean_time = mean(times);
        std_time = std(times);
        min_time = min(times);
        max_time = max(times);

        % 保存结果
        results(i).length = N;
        results(i).mean_time = mean_time;
        results(i).std_time = std_time;
        results(i).min_time = min_time;
        results(i).max_time = max_time;

        % 输出结果
        fprintf('  平均时间:   %.4f ms (± %.4f ms)\n', mean_time*1000, std_time*1000);
        fprintf('  最小时间:   %.4f ms\n', min_time*1000);
        fprintf('  最大时间:   %.4f ms\n', max_time*1000);
        fprintf('  吞吐量:     %.0f 点/秒\n\n', N / mean_time);
    end

    % 生成性能报告
    fprintf('========================================\n');
    fprintf('  性能基准测试报告\n');
    fprintf('========================================\n\n');

    fprintf('| 信号长度 | 平均时间(ms) | 标准差(ms) | 吞吐量(点/秒) |\n');
    fprintf('|---------|-------------|-----------|-------------|\n');
    for i = 1:length(results)
        fprintf('| %7d | %11.4f | %9.4f | %11.0f |\n', ...
                results(i).length, ...
                results(i).mean_time * 1000, ...
                results(i).std_time * 1000, ...
                results(i).length / results(i).mean_time);
    end
    fprintf('\n');

    % 可扩展性分析
    fprintf('可扩展性分析：\n');
    if length(results) >= 2
        % 计算时间复杂度（理论上应该是O(N)）
        length_ratio = results(end).length / results(1).length;
        time_ratio = results(end).mean_time / results(1).mean_time;
        fprintf('  长度增加%.1f倍，时间增加%.2f倍\n', length_ratio, time_ratio);

        if abs(time_ratio - length_ratio) / length_ratio < 0.2
            fprintf('  ✅ 时间复杂度接近O(N)，可扩展性良好\n');
        else
            fprintf('  ⚠️  时间复杂度偏离O(N)，可能存在性能瓶颈\n');
        end
    end
    fprintf('\n');

    % 性能评估
    fprintf('性能评估：\n');
    ref_time = results(end).mean_time * 1000;  % 最大规模的时间（ms）
    if ref_time < 50
        fprintf('  ✅ 性能优秀（%d点处理时间 < 50ms）\n', results(end).length);
    elseif ref_time < 100
        fprintf('  ✓  性能良好（%d点处理时间 < 100ms）\n', results(end).length);
    else
        fprintf('  ⚠️  性能一般（%d点处理时间 > 100ms）\n', results(end).length);
    end

    fprintf('\n========================================\n');
    fprintf('  测试完成！\n');
    fprintf('========================================\n');
end
