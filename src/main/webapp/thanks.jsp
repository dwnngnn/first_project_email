 
<%@ page contentType="text/html;charset=UTF-8" language="java" %>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Murach's Java Servlets and JSP</title>
    <link rel="stylesheet" href="styles/main.css">
</head>
<body>

    <%@ include file="/WEB-INF/includes/header.html" %>

    <h1>Thanks for joining our email list</h1>
    <p>Here is the information that you entered:</p>

    <table>
        <tr>
            <th>Email:</th>
            <td>${requestScope.user.email}</td>
        </tr>
        <tr>
            <th>First Name:</th>
            <td>${requestScope.user.firstName}</td>
        </tr>
        <tr>
            <th>Last Name:</th>
            <td>${requestScope.user.lastName}</td>
        </tr>
    </table>

    <hr>

    <h2>Additional Information</h2>

    <p>Current Date: ${requestScope.currentDate}</p>

    <h3>First User</h3>
    <p>Email: ${sessionScope.users[0].email}</p>
    <p>First Name: ${sessionScope.users[0].firstName}</p>
    <p>Last Name: ${sessionScope.users[0].lastName}</p>

    <h3>Second User</h3>
    <p>Email: ${sessionScope.users[1].email}</p>
    <p>First Name: ${sessionScope.users[1].firstName}</p>
    <p>Last Name: ${sessionScope.users[1].lastName}</p>

    <hr>

    <p>
        Customer Service Email:
        ${initParam.custServEmail}
    </p>

    <p>To enter another email address, click on the Back button in your browser or the Return button below.</p>

    <form action="emailList" method="get">
        <input type="hidden" name="action" value="join">
        <input type="submit" value="Return">
    </form>

    <%@ include file="/WEB-INF/includes/footer.jsp" %>

</body>
</html>