
package murach.email;

import java.io.*;
import javax.servlet.*;
import javax.servlet.http.*;
import java.util.Calendar;
import java.util.ArrayList;
import murach.business.User;

public class EmailListServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String url = "/index.jsp";
        String action = request.getParameter("action");

        System.out.println("EmailListServlet action: " + action);
        log("EmailListServlet action: " + action);

        if (action == null) {
            action = "join";
        }

        if (action.equals("join")) {
            url = "/index.jsp";

        } else if (action.equals("add")) {
            String firstName = request.getParameter("firstName");
            String lastName = request.getParameter("lastName");
            String email = request.getParameter("email");

            User user = new User(firstName, lastName, email);

            String message;

            if (firstName == null || lastName == null || email == null ||
                firstName.trim().isEmpty() ||
                lastName.trim().isEmpty() ||
                email.trim().isEmpty()) {

                message = "Please fill out all three text boxes.";
                url = "/index.jsp";

            } else {
                message = "";
                url = "/thanks.jsp";
            }

            request.setAttribute("user", user);
            request.setAttribute("message", message);
            if (message.isEmpty()) {
                HttpSession session = request.getSession();
                @SuppressWarnings("unchecked")
                ArrayList<User> users =
                        (ArrayList<User>) session.getAttribute("users");

                if (users == null) {
                    users = new ArrayList<>();
                }

                users.add(user);
                session.setAttribute("users", users);
            }
        }

        Calendar calendar = Calendar.getInstance();

        request.setAttribute("currentDate", calendar.getTime());

        getServletContext()
                .getRequestDispatcher(url)
                .forward(request, response);
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        doPost(request, response);
    }
}
