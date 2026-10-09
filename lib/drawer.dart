import 'package:flutter/material.dart';

class YourDrawer extends StatefulWidget {
  const YourDrawer({super.key});

  @override
  State<YourDrawer> createState() => _YourDrawerState();
}

class _YourDrawerState extends State<YourDrawer> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Drawer'),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: const [
            DrawerHeader(
              child: UserAccountsDrawerHeader(
                accountName: Text('khaled'),
                accountEmail: Text('kaled@gmail.com'),
                currentAccountPictureSize: Size.square(50),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.blue,
                  child: Text(
                    'K',
                    style: TextStyle(fontSize:25.0, color: Colors.black)
                  )
                ),
              ),
            ),
            ListTile(
              leading:  Icon(Icons.person, size: 25),
              title: Text("My Profile"),
            ),
             ListTile(
              leading:  Icon(Icons.book_rounded, size: 25),
              title: Text("My Course"),
            ),
            ListTile(
              
              leading:  Icon(Icons.logout, size: 25),
              title: Text("Logout"),
            ),
          ],
        ),
      ),
    );
  }
}