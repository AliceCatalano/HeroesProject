function pathLength = getPathLength(coordinates)
    %Calculation of the differences (vectors) between points
    differences = diff(coordinates);
 
    %Number of vectors
    [n,~] = size(differences);
 
    %Sum of the vector modules
    sum = 0;
    for i=1:n
        sum = sum + norm(differences(i,:));
    end
    pathLength = sum;
end
