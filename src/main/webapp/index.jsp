
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@ taglib prefix="c"
    uri="http://java.sun.com/jsp/jstl/core" %>

<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Murach's Java Servlets and JSP</title>
    <link rel="stylesheet" href="styles/main.css" type="text/css">
</head>
<body>

    <%-- Include Header --%>
    <%@ include file="/WEB-INF/includes/header.html" %>

    <h1>Join our email list</h1>
    <p>To join our email list, enter your name and email address below.</p>

    <p><i>${message}</i></p>

    <form action="emailList" method="get">
        <input type="hidden" name="action" value="add">

        <label>Email:</label>
        <input type="email" name="email" value="${user.email}"><br>

        <label>First Name:</label>
        <input type="text" name="firstName" value="${user.firstName}"><br>

        <label>Last Name:</label>
        <input type="text" name="lastName" value="${user.lastName}"><br>

        <input type="submit" id="submit" value="Join Now">
    </form>

    <%-- Include Footer --%>
    <%@ include file="/WEB-INF/includes/footer.jsp" %>

</body>
</html>
