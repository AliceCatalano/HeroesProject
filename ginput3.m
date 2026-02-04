function [x, y, z] = ginput3(n)
%GINPUT3  3D version of ginput: click points in a 3D plot
%   [x, y, z] = ginput3;          % click any number of points, press Enter to stop
%   [x, y, z] = ginput3(N);       % click exactly N points
%
% Returns the (x, y, z) coordinates of points you clicked on.

if nargin < 1
    n = Inf;
end

ax = gca;
disp('Click on the 3D trajectory; press Enter to finish.');

[x, y, z] = deal([]);
count = 0;

while count < n
    try
        [x2, y2, button] = ginput(1);
    catch
        break;
    end
    if isempty(x2)
        break; % Enter pressed
    end
    cp = get(ax, 'CurrentPoint');
    xyz = cp(1,1:3);
    count = count + 1;
    x(count,1) = xyz(1);
    y(count,1) = xyz(2);
    z(count,1) = xyz(3);
    plot3(x(count), y(count), z(count), 'kp', 'MarkerFaceColor','y', 'MarkerSize',10);
    fprintf('Clicked: (%.5f, %.5f, %.5f)\n', x(count), y(count), z(count));
end
end
